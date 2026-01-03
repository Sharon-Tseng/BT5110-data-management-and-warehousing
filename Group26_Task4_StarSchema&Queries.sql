DROP TABLE IF EXISTS dim_team;
DROP TABLE IF EXISTS dim_rider;
DROP TABLE IF EXISTS dim_stage;
DROP TABLE IF EXISTS fact_results;

----------------------------------------------------
---- Dimension table: rider, team, stage
----------------------------------------------------

-- Rider dimension
CREATE TABLE dim_rider(
	rider_id INT PRIMARY KEY,
	rider_name VARCHAR NOT NULL,
	dob DATE,
	iso VARCHAR,
	rider_country_name VARCHAR
);

INSERT INTO dim_rider (rider_id, rider_name, dob, iso, rider_country_name)
SELECT bib, rider_name, dob, ISO_rider, c.country_name
FROM rider r
LEFT JOIN country c
ON r.ISO_rider = c.ISO;


-- Team dimension
CREATE TABLE dim_team(
	team_id SERIAL PRIMARY KEY,
	team_name VARCHAR NOT NULL,
	iso VARCHAR(3) NOT NULL,
	team_country_name VARCHAR
);

INSERT INTO dim_team (team_name, iso, team_country_name)
SELECT t.team_name, t.ISO, c.country_name
FROM team t
INNER JOIN country c
ON t.ISO = c.ISO;


-- Stage dimension
CREATE TABLE dim_stage(
	stage_id SERIAL PRIMARY KEY,
	day DATE NOT NULL,
	type VARCHAR NOT NULL,
	start_location VARCHAR NOT NULL,
	finish_location VARCHAR NOT NULL,
	length NUMERIC (10,1) NOT NULL
		CHECK (length > 0)
);

INSERT INTO dim_stage(stage_id, day, type, start_location, finish_location, length)
SELECT * FROM stage;


SELECT * FROM dim_rider;
SELECT * FROM dim_team;
SELECT * FROM dim_stage;

------------------------------------------------------------------
------------------ Fact Table 1: fact_results --------------------
------------------------------------------------------------------

CREATE TABLE fact_results (
	results_id SERIAL PRIMARY KEY,
    rider_id INT NOT NULL,
	team_id INT NOT NULL,
    stage_id INT NOT NULL,
	rank INT NOT NULL CHECK (rank > 0),
    full_time INT NOT NULL CHECK (full_time >= 0),
    bonus INT NOT NULL CHECK (bonus >= 0),
	penalty INT NOT NULL CHECK (penalty >= 0),
	adjusted_full_time INT NOT NULL CHECK (adjusted_full_time >= 0),
	adjusted_cumulative_time INT CHECK (adjusted_cumulative_time >= 0),
	
    FOREIGN KEY (rider_id) REFERENCES dim_rider(rider_id) ON UPDATE CASCADE ON DELETE CASCADE,
    FOREIGN KEY (stage_id) REFERENCES dim_stage(stage_id) ON UPDATE CASCADE ON DELETE CASCADE,
    FOREIGN KEY (team_id) REFERENCES dim_team(team_id) ON UPDATE CASCADE ON DELETE CASCADE
);

INSERT INTO fact_results(rider_id, team_id, stage_id, rank, full_time, bonus, penalty, adjusted_full_time, adjusted_cumulative_time)
SELECT res.bib, dt.team_id, res.stage_id, res.rank, res.full_time, res.bonus, res.penalty, (res.full_time - bonus + penalty) AS adjusted_full_time, NULL
FROM results res
INNER JOIN rider r ON res.bib = r.bib  
INNER JOIN team t ON r.team_name = t.team_name             
INNER JOIN dim_team dt ON t.team_name = dt.team_name
INNER JOIN dim_stage ds ON res.stage_id = ds.stage_id;

WITH CumulativeCalculation AS (
    SELECT fr.results_id,
        SUM(fr.full_time - fr.bonus + fr.penalty) OVER (PARTITION BY fr.rider_id ORDER BY fr.stage_id) AS new_cumulative_time
    FROM fact_results fr
)
UPDATE fact_results
SET adjusted_cumulative_time = cc.new_cumulative_time
FROM CumulativeCalculation cc
WHERE fact_results.results_id = cc.results_id;

SELECT * FROM fact_results;


----------------------------------------------------------------------------------------
-------------------------------------- Test Queries ------------------------------------
-----------------------------------------------------------------------------------------
-- 1. get the cumulative time per rider per stage

-- Star Schema Query:
-- Note: bib (rider_id) in 154 and 64 withdrew after stage 1
-- Query complete: 00:00:00.080
SELECT rider_id, stage_id, adjusted_cumulative_time
FROM fact_results fr;

-- Normalized Schema Query:
-- Query complete: 00:00:00.082
SELECT r.bib, res.stage_id, SUM(res.full_time - res.bonus + res.penalty) AS adjusted_cumulative_time
FROM results res  
INNER JOIN rider r ON res.bib = r.bib  
GROUP BY r.bib, res.stage_id
ORDER BY r.bib, res.stage_id;


-- 2. At each stage, find the rider whose rank = 1 and the rider rank last, and the time gap between them
-- Star Schema
-- Query complete: 00:00:00.075
SELECT DISTINCT
    sub.stage_id,
    sub.stage_fastest_time,
    sub.stage_slowest_time,
    (sub.stage_slowest_time - sub.stage_fastest_time) AS time_difference
FROM (
	SELECT fr.stage_id,
        MIN(fr.adjusted_full_time) OVER (PARTITION BY fr.stage_id) AS stage_fastest_time,
        MAX(fr.adjusted_full_time) OVER (PARTITION BY fr.stage_id) AS stage_slowest_time
    FROM fact_results fr
) AS sub
ORDER BY sub.stage_id;

-- Normalized Schema
-- Query complete: 00:00:00.122
SELECT
    s.stage_id,
    st.stage_fastest_time,
    st.stage_slowest_time,
    (st.stage_slowest_time - st.stage_fastest_time) AS time_difference
FROM stage s
INNER JOIN(
	SELECT
		inner_res.stage_id,
        MIN(inner_res.adjusted_stage_time) AS stage_fastest_time,
        MAX(inner_res.adjusted_stage_time) AS stage_slowest_time
    FROM(SELECT
        	res.stage_id,
            (res.full_time - bonus + penalty) AS adjusted_stage_time
        FROM results res) AS inner_res
        GROUP BY inner_res.stage_id) AS st 
ON s.stage_id = st.stage_id
ORDER BY s.stage_id;


-- 3. Get the "Best Team Classification" (i.e., team has the lowest sum of the 3 best riders' time)
-- Star Schema 
-- Query complete: 00:00:00.560
WITH final_rider_time AS(
	SELECT fr.rider_id, fr.team_id, fr.adjusted_cumulative_time
	FROM fact_results fr
	WHERE fr.stage_id = (
		SELECT MAX(inner_fr.stage_id)
		FROM fact_results inner_fr
		WHERE inner_fr.rider_id = fr.rider_id)
),
team_rider_rank AS (
	SELECT 
		frt.team_id,
		frt.adjusted_cumulative_time AS final_time,
		RANK() OVER (PARTITION BY frt.team_id ORDER BY frt.adjusted_cumulative_time ASC) AS team_internal_rank
	FROM final_rider_time frt	
)

SELECT trr.team_id, SUM(trr.final_time) AS total_top_3_time
FROM team_rider_rank trr
WHERE trr.team_internal_rank <= 3
GROUP BY trr.team_id
ORDER BY total_top_3_time ASC
LIMIT 1;


-- Normalized schema
-- Query complete: 00:00:00.657

WITH norm_cum_time AS(
	SELECT 
		r.bib AS rider_id,
		r.team_name,
		res.stage_id,
		(res.full_time - bonus + penalty) AS adjusted_stage_time,
		SUM(res.full_time - bonus + penalty) OVER (PARTITION BY res.bib ORDER BY res.stage_id) AS cum_time
	FROM results res
	INNER JOIN rider r ON res.bib = r.bib
),
norm_rider_final_time AS (
	SELECT nct.team_name, nct.cum_time,
			RANK() OVER (PARTITION BY nct.team_name ORDER BY nct.cum_time ASC) AS team_internal_rank
	FROM norm_cum_time nct
	WHERE nct.stage_id = (
				SELECT MAX(inner_nct.stage_id)
				FROM norm_cum_time inner_nct
				WHERE inner_nct.rider_id = nct.rider_id))

SELECT team_name, SUM(cum_time) AS total_top_3_time
FROM norm_rider_final_time 
WHERE team_internal_rank <= 3
GROUP BY team_name
ORDER BY total_top_3_time
LIMIT 1;
