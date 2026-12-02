select * from player_seasons;
create type season_stats AS (
			season integer,
			gp integer,
			pts real,
			reb real,
			ast real
				)

create table players (
			player_name text,
			height text,
			college text,
			country text,
			draft_year text,
			draft_round text,
			draft_number text,
			season_stats season_stats[],
			current_season integer,
			primary key (player_name, current_season)
			
			)

WITH yesterday AS (
			SELECT * FROM players
			WHERE current_season = 1995
			
),
	today AS (
		 SELECT * FROM player_seasons
		 WHERE season = 1996
	)		


SELECT * FROM today t FULL OUTER JOIN yesterday y
		ON t.player_name = y.player_name
			