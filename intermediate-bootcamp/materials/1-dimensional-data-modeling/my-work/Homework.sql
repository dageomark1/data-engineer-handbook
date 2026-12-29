select * from actor_films limit 10;
    --order by asc;



-- 1- Create a DDL for an actors table
--films: An array of struct
create type film_stats as (
    film_name text,
    votes integer,
    rating real,
    film_id text
                  );

--actor's performance quality
create type quality_class as enum('star', 'good', 'average', 'bad');

-- drop table if exists actors;
-- drop type if exists films;
-- drop type if exists quality_class;
-- drop type if exists film_stats;

-- creation of actor's table.
create table actors(
    actor_id text,
    actor_name text,
    films film_stats[],
    quality_class quality_class,
    current_year integer,
    is_active boolean,
    primary key (actor_id, current_year)
);

drop table if exists actors;
-- 2-Cumulative table generation query: Write a query
-- that populates the actors table one year at a time.
---------------------------------
do $$
declare
    v_previous_year integer := 1969;
    v_current_year integer := 1970;

begin
    while v_current_year <= 2021 loop
        insert into actors
        with yesterday as (
        select *
        from actors
        where actors.current_year = v_previous_year  -- previous year
),
    today as (
        select
        actorid as actor_id,
        max(actor) as actor_name,
        array_agg(row
            (film, votes, rating, filmid)::film_stats) as films,
        avg(rating) as avg_rating
        from actor_films
        where year = v_current_year
        group by actorid
    )
    select
    coalesce(t.actor_id, y.actor_id) as actor_id,
    coalesce(t.actor_name, y.actor_name) as actor_name,
    case
        when y.films is null then t.films     -- new actor
        when t.actor_id is not null then y.films || t.films  --add this year's film
        else y.films             -- no film this year
    end as films,
    case
        when t.actor_id is not null then
        (
        case
            when t.avg_rating > 8 then 'star'
            when t.avg_rating > 7 and t.avg_rating <= 8 then 'good'
            when t.avg_rating > 6 and t.avg_rating <= 7 then 'average'
            else 'bad'
        end
        )::quality_class
    else y.quality_class    -- keep last active year's class
    end as quality_class,
    v_current_year as v_current_year,
    (t.actor_id is not null) as is_active
    from today t
    full outer join yesterday y on t.actor_id = y.actor_id;

-- Advance to the next year
        v_previous_year := v_current_year;
        v_current_year := v_current_year +1;
    end loop;

end $$;


select * from actors
order by quality_class;

--3- Create a DDL for an actors_history_scd table
drop table if exists actors_history_scd;

create table actors_history_scd(
    actor_id text,
    actor_name text,
    quality_class quality_class,
    is_active boolean,
    start_date integer,
    end_date integer,
    primary key (actor_id, start_date)
);

-- 4- Write a "backfill" query that can populate the entire
-- actors_history_scd table in a single query

--step1: Identification of changes in actor status
insert into actors_history_scd(
    actor_id,
        actor_name,
        quality_class,
        is_active,
        start_date,
        end_date)
--step2: Identification of new historical periods
-- Assign a group to each historical period
-- by using a cumulative sum of the change indicator
with actors_previous as (
    select *,
           lag(quality_class) over (
               partition by actor_id
               order by current_year) as previous_quality_class,
            lag(is_active) over (
                partition by actor_id
                order by current_year) as previous_is_active
    from actors
    ),

change_flags as (
    select *,
           case
               when previous_quality_class is distinct from quality_class
                or previous_is_active is distinct from is_active
                then 1
                else 0
            end as change_indicator
    from actors_previous
    ),

grouped_actors as (
    select *,
           sum(change_indicator) over (
               partition by actor_id
               order by current_year) as historical_group
    from change_flags
    )

select
    actor_id,
    max(actor_name) as actor_name,
    max(quality_class::text)::quality_class as quality_class,
    max(is_active::integer)::boolean as is_active,
    min(current_year) as start_date,
    max(current_year) as end_date
from grouped_actors
group by actor_id, historical_group
order by actor_id, historical_group;

select * from actors_history_scd;

--5-  Write an "incremental" query that combines the
-- previous year's SCD data with new incoming data
-- from the actors table.

with today as (
    select actor_id,
           actor_name,
           quality_class,
           is_active
    from actors
    where current_year = 2022
),
    updated as (
        update actors_history_scd as h
        set end_date = 2022
        from today as t
        where h.actor_id = t.actor_id
            and h.end_date = 2021
            and h.quality_class is not distinct from t.quality_class
            and h.is_active is not distinct from t.is_active
        returning h.actor_id
    )

insert into actors_history_scd(
            actor_id,
            actor_name,
            quality_class,
            is_active,
            start_date,
            end_date
    )
    select
        t.actor_id,
        t.actor_name,
        t.quality_class,
        t.is_active,
        2022 as start_date,
        2022 as end_date
    from today as t
    where not exists(
        select 1
        from updated as u
        where u.actor_id = t.actor_id
    );


select * from actors_history_scd
where end_date =2021;
