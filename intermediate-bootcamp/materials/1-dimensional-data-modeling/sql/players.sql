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

SELECT 

		coalesce(t.player_name, y.player_name) as player_name,
		coalesce(t.height, y.height) as height,
		coalesce(t.college, y.college) as college,
		coalesce(t.draft_year, y.draft_year) as draft_year,
		coalesce(t.draft_round, y.draft_round) as draft_round,
		coalesce(t.draft_number, y.draft_number) as draft_number
		CASE WHEN y.season_stats is null 
			then array[row(
			t.season, 
			t.gp, 
			t.pts, 
			t.reb, 
			t.ast)::season_stats] 
		else y.season_stats || array[row(
			y.season, 
			y.gp, 
			y.pts, 
			y.reb, 
			y.ast
			)::season_stats] 
	 end 

 FROM today t FULL OUTER JOIN yesterday y
		ON t.player_name = y.player_name
