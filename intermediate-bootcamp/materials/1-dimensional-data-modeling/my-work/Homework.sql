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
insert into actors
with yesterday as (
    select * from actors
             where current_year = 1969  -- previous year
),
    today as (
        select
        actorid as actor_id,
        max(actor) as actor_name,
        array_agg(row
            (film, votes, rating, filmid)::film_stats) as films,
        avg(rating) as avg_rating
        from actor_films
        where year = 1970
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
    1970 as current_year,
    (t.actor_id is not null) as is_active
from today t
full outer join yesterday y on t.actor_id = y.actor_id;


select * from actors
order by quality_class;

--Create a DDL for an actors_history_scd table