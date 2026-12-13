-- select * from player_seasons;

-- create type season_stats AS (
-- 			season integer,
-- 			gp integer,
-- 			pts real,
-- 			reb real,
-- 			ast real
-- 				)

-- creation of table to see palyers's performance
-- CREATE TYPE scoring_class AS ENUM('star','good','average','bad');
	

-- DELETE TABLE
-- DROP TABLE players;



-- CREATE TABLE
-- create table players (
-- 			player_name text,
-- 			height text,
-- 			college text,
-- 			country text,
-- 			draft_year text,
-- 			draft_round text,
-- 			draft_number text,
-- 			season_stats season_stats[],
-- 			scoring_class scoring_class,
-- 			years_since_last_season INTEGER,
			
-- 			current_season integer,
-- 			primary key (player_name, current_season)
			
-- 			);
			

INSERT INTO players
WITH yesterday AS (
			SELECT * FROM players
			WHERE current_season = 2000
			
),
	today AS (
		 SELECT * FROM player_seasons
		 WHERE season = 2001)		
SELECT 

		coalesce(t.player_name, y.player_name) as player_name,
		coalesce(t.height, y.height) as height,
		coalesce(t.college, y.college) as college,
		coalesce(t.country, y.country) as country,
		coalesce(t.draft_year, y.draft_year) as draft_year,
		coalesce(t.draft_round, y.draft_round) as draft_round,
		coalesce(t.draft_number, y.draft_number) as draft_number,
CASE
	WHEN y.season_stats IS NULL 
			then array[row(
			t.season, 
			t.gp, 
			t.pts, 
			t.reb, 
			t.ast
			)::season_stats] 
	WHEN t.season IS NOT NULL
		THEN y.season_stats || array[row(
			t.season, 
			t.gp, 
			t.pts, 
			t.reb, 
			t.ast
			)::season_stats]
	ELSE y.season_stats
END AS season_stats,

case 
	WHEN t.season IS not null then
	 case 
		WHEN t.pts > 20 THEN 'star'
		WHEN t.pts > 15 THEN 'good'
		WHEN t.pts > 10 THEN 'average'
		ELSE 'bad'
	END:: scoring_class
	ELSE y.scoring_class
END AS scoring_class,

CASE WHEN t.season IS NOT NULL THEN 0
	 ELSE y.years_since_last_season + 1
END AS years_since_last_season,


	COALESCE(t.season, y.current_season +1) as current_season


 FROM today t FULL OUTER JOIN yesterday y
		ON t.player_name = y.player_name;


-- SELECT 
-- 	player_name,
-- 	(season_stats[1]::season_stats).pts AS first_season,
-- 	(season_stats[cardinality(season_stats)]::season_stats).pts AS latest_season
-- 	from players 
-- 		WHERE current_season = 2001;


SELECT 
	player_name,
  (season_stats[cardinality(season_stats)]::season_stats).pts/
	CASE WHEN (season_stats[1]::season_stats).pts = 0 THEN 1 ELSE (season_stats[1]::season_stats).pts END
	
	from players 
		WHERE current_season = 2001
    AND scoring_class ='star'


-- WITH unnested AS(

-- SELECT player_name,
-- 	unnest(season_stats)::season_stats AS season_stats
-- 	FROM players
-- WHERE current_season = 2001)
-- -- AND player_name = 'Michael Jordan')

-- SELECT player_name,
-- (season_stats::season_stats).*
-- FROM unnested
