--E1:summary
CREATE VIEW V_Active_Rider_Results AS
SELECT 
    R.bib,
    R.rider_name,
    RS.stage_id, 
    (RS.full_time + RS.penalty - RS.bonus) AS adjusted_time,
    RS.rank AS stage_rank
FROM 
    rider AS R
JOIN 
    results AS RS ON R.bib = RS.bib
WHERE 
    R.bib NOT IN (SELECT bib FROM exit);

SELECT * FROM V_Active_Rider_Results;

CREATE VIEW GCClassification AS
SELECT
    GC_Time.bib,
    GC_Time.rider_name,
    GC_Time.cumulative_time,
    RANK() OVER (ORDER BY GC_Time.cumulative_time ASC) AS gc_rank
FROM
(   SELECT
        V.bib,
        V.rider_name,
        SUM(V.adjusted_time) AS cumulative_time
    FROM
        V_Active_Rider_Results AS V
    GROUP BY
        V.bib, V.rider_name
) AS GC_Time;

SELECT * FROM GCClassification;


--E1:details
--drop view Daily_GC_Progression;
CREATE VIEW Daily_GC_Progression AS
WITH Daily_Cumulative AS (
    SELECT
        V.bib,
        V.rider_name,
        V.stage_id,
        SUM(V.adjusted_time) OVER (PARTITION BY V.bib ORDER BY V.stage_id ASC) AS cumulative_time
    FROM
        V_Active_Rider_Results AS V
),
Daily_Ranked AS (
    SELECT
        D.bib,
        D.rider_name,
        D.stage_id,
        D.cumulative_time,
        RANK() OVER (PARTITION BY D.stage_id ORDER BY D.cumulative_time ASC) AS daily_rank
    FROM Daily_Cumulative AS D
)
SELECT
    R.bib,
    R.rider_name,
    s.day,
	s.start_location,
	s.finish_location,
	s.type,
	s.length,
    R.cumulative_time,
    R.daily_rank,
    LAG(R.daily_rank, 1) OVER (PARTITION BY R.bib ORDER BY R.stage_id ASC) AS previous_daily_rank,
    (R.daily_rank - LAG(R.daily_rank, 1) OVER (PARTITION BY R.bib ORDER BY R.stage_id ASC)) AS daily_rank_change
FROM Daily_Ranked AS R
LEFT JOIN stage s ON R.stage_id = s.stage_id;

select * from Daily_GC_Progression;

--E2
--drop view stage_details;
CREATE VIEW stage_details AS
WITH stage_records AS(
	SELECT 
		s.day, 
		s.start_location, 
		s.finish_location, 
		s.type, 
		s.length, 
		r.bib,
		(r.full_time + r.penalty - r.bonus) AS adjusted_time,
		r.rank
	FROM stage s
	LEFT JOIN results r ON s.stage_id = r.stage_id
),
rider_records AS(
	SELECT 
		r.bib,
		r.rider_name, 
		r.team_name,
		c.country_name AS rider_country
	FROM rider r
	LEFT JOIN country c ON r.iso_rider = c.iso
),
team_records AS(
	SELECT
		t.team_name,
		c.country_name AS team_country
	FROM team t
	LEFT JOIN country c ON t.iso = c.iso
)
SELECT 
	s.day,
	s.start_location, 
	s.finish_location, 
	s.type, 
	s.length,
	s.adjusted_time,
	s.rank,
	r.rider_name,
	r.rider_country,
	r.team_name,
	t.team_country	
FROM stage_records s
LEFT JOIN rider_records r ON s.bib = r.bib
LEFT JOIN team_records t ON r.team_name = t.team_name
ORDER BY s.day
;

select * from stage_details;

--view from team
--drop view stage_team_records;
CREATE VIEW stage_team_records AS
SELECT s.day,
		s.team_name,
		s.team_country,
		s.rider_name,
		s.rider_country,
		s.adjusted_time,
		s.rank
FROM stage_details s
WHERE s.rank <= 10
;

--E9
CREATE VIEW nation_best_gc AS
SELECT 
    c.ISO,
    c.country_name,
    MIN(g.gc_rank) AS best_gc_rank
FROM gc_rank g
JOIN country c ON g.ISO_rider = c.ISO
GROUP BY c.ISO, c.country_name;

CREATE VIEW nation_outcomes_long AS
SELECT 
    c.ISO,
    c.country_name,
    nb.best_gc_rank,
    'Total Wins' AS metric_type,
    COUNT(CASE WHEN re.rank = 1 THEN 1 END) AS metric_value
FROM results re
JOIN rider r ON re.bib = r.bib
JOIN country c ON r.ISO_rider = c.ISO
JOIN nation_best_gc nb ON c.ISO = nb.ISO
GROUP BY c.ISO, c.country_name, nb.best_gc_rank
UNION ALL
SELECT 
    c.ISO,
    c.country_name,
    nb.best_gc_rank,
    'Total Podiums' AS metric_type,
    COUNT(CASE WHEN re.rank <= 3 THEN 1 END) AS metric_value
FROM results re
JOIN rider r ON re.bib = r.bib
JOIN country c ON r.ISO_rider = c.ISO
JOIN nation_best_gc nb ON c.ISO = nb.ISO
GROUP BY c.ISO, c.country_name, nb.best_gc_rank;

CREATE VIEW country_rider_details AS
SELECT 
    c.ISO,
    c.country_name AS rider_country,
    rd.rider_name,
    s.day,
    rs.stage_id,
    rs.rank,
    'Total Wins' AS result_type
FROM results rs
LEFT JOIN rider rd ON rs.bib = rd.bib
LEFT JOIN stage s ON rs.stage_id = s.stage_id
LEFT JOIN country c ON c.ISO = rd.ISO_rider
WHERE rs.rank = 1
UNION ALL
SELECT 
    c.ISO,
    c.country_name AS rider_country,
    rd.rider_name,
    s.day,
    rs.stage_id,
    rs.rank,
    'Total Podiums' AS result_type
FROM results rs
LEFT JOIN rider rd ON rs.bib = rd.bib
LEFT JOIN stage s ON rs.stage_id = s.stage_id
LEFT JOIN country c ON c.ISO = rd.ISO_rider
WHERE rs.rank <= 3
UNION ALL
SELECT 
    c.ISO,
    c.country_name AS rider_country,
    rd.rider_name,
    s.day,
    rs.stage_id,
    rs.rank,
    'Other' AS result_type
FROM results rs
LEFT JOIN rider rd ON rs.bib = rd.bib
LEFT JOIN stage s ON rs.stage_id = s.stage_id
LEFT JOIN country c ON c.ISO = rd.ISO_rider
WHERE rs.rank > 3;

--E3
CREATE OR REPLACE VIEW rider_stage_adjusted AS
SELECT
    r.bib,
    r.rider_name,
    r.team_name,
    s.stage_id,
    s.day,
    s.type,
    (res.full_time - res.bonus + res.penalty) AS adjusted_time
FROM results res
JOIN rider r ON res.bib = r.bib
JOIN stage s ON res.stage_id = s.stage_id;

CREATE OR REPLACE VIEW rider_total_adjusted AS
SELECT
    r.team_name,
    r.bib,
    r.rider_name,
    SUM(adjusted_time) AS total_adjusted_time,
    AVG(adjusted_time) AS avg_stage_time,
    COUNT(stage_id) AS stages_completed
FROM rider_stage_adjusted r
GROUP BY r.team_name, r.bib, r.rider_name
ORDER BY r.team_name, total_adjusted_time;

CREATE OR REPLACE VIEW team_total_adjusted AS
SELECT
    team_name,
    SUM(total_adjusted_time) AS team_total_time,
    COUNT(bib) AS rider_count
FROM rider_total_adjusted
GROUP BY team_name
ORDER BY team_total_time;

CREATE OR REPLACE VIEW team_contribution AS
SELECT
    r.team_name,
    r.rider_name,
    r.total_adjusted_time,
    t.team_total_time,
    ROUND(r.total_adjusted_time / t.team_total_time * 100, 2) AS contribution_percent
FROM rider_total_adjusted r
JOIN team_total_adjusted t
ON r.team_name = t.team_name
ORDER BY r.team_name, contribution_percent DESC;

--E6 code:
CREATE OR REPLACE VIEW rider_avg_speed_by_type AS
SELECT
    r.bib,
    r.rider_name,
    r.team_name,
    s.type,
    ROUND(SUM(s.length) / SUM(res.full_time / 3600.0), 2) AS avg_speed_kmh
FROM results res
JOIN stage s ON res.stage_id = s.stage_id
JOIN rider r ON res.bib = r.bib
GROUP BY r.bib, r.rider_name, r.team_name, s.type;

CREATE OR REPLACE VIEW overall_avg_speed_by_type AS
SELECT
    s.type,
    ROUND(SUM(s.length) / SUM(res.full_time / 3600.0), 2) AS avg_speed_kmh
FROM results res
JOIN stage s ON res.stage_id = s.stage_id
GROUP BY s.type;

CREATE OR REPLACE VIEW rider_speed_diff_by_type AS
SELECT
    r.bib,
    r.rider_name,
    r.team_name,
    r.type,
    r.avg_speed_kmh AS rider_avg_speed,
    o.avg_speed_kmh AS overall_avg_speed,
    ROUND(r.avg_speed_kmh - o.avg_speed_kmh, 2) AS speed_diff
FROM rider_avg_speed_by_type r
JOIN overall_avg_speed_by_type o USING (type)
ORDER BY r.team_name, r.rider_name, r.type;

CREATE OR REPLACE VIEW team_avg_speed_by_type AS
SELECT
    r.team_name,
    s.type,
    ROUND(SUM(s.length) / SUM(res.full_time / 3600.0), 2) AS avg_speed_kmh
FROM results res
JOIN stage s ON res.stage_id = s.stage_id
JOIN rider r ON res.bib = r.bib
GROUP BY r.team_name, s.type;

CREATE OR REPLACE VIEW team_type_speed_diff AS
SELECT
    t.team_name,
    t.type,
    t.avg_speed_kmh AS team_avg_speed,
    o.avg_speed_kmh AS overall_avg_speed,
    ROUND(t.avg_speed_kmh - o.avg_speed_kmh, 2) AS speed_diff
FROM team_avg_speed_by_type t
JOIN overall_avg_speed_by_type o USING (type)
ORDER BY t.team_name, t.type;

CREATE OR REPLACE VIEW rider_top10_details AS
SELECT 
    r.bib,
    rd.rider_name,
    rd.team_name,
    s.stage_id,
    s.day,
    s.type AS stage_type,
    s.start_location,
    s.finish_location,
    r.rank,
    r.full_time,
    r.bonus,
    r.penalty
FROM results r
JOIN rider rd ON r.bib = rd.bib
JOIN stage s ON r.stage_id = s.stage_id
WHERE r.rank <= 10
ORDER BY rd.rider_name, s.day;

CREATE OR REPLACE VIEW rider_top10_summary AS
SELECT 
    r.bib,
    rd.rider_name,
    rd.team_name,
    COUNT(*) AS top10_count
FROM results r
JOIN rider rd ON r.bib = rd.bib
WHERE r.rank <= 10
GROUP BY r.bib, rd.rider_name, rd.team_name
ORDER BY top10_count DESC, rd.rider_name;

CREATE OR REPLACE VIEW team_top10_summary AS
SELECT 
    rd.team_name,
    COUNT(*) AS top10_count
FROM results r
JOIN rider rd ON r.bib = rd.bib
WHERE r.rank <= 10
GROUP BY rd.team_name
ORDER BY top10_count DESC, rd.team_name;

CREATE OR REPLACE VIEW team_top10_details AS
SELECT 
    rd.team_name,
    rd.rider_name,
    r.bib,
    s.stage_id,
    s.day,
    s.type AS stage_type,
    s.start_location,
    s.finish_location,
    r.rank,
    r.full_time,
    r.bonus,
    r.penalty
FROM results r
JOIN rider rd ON r.bib = rd.bib
JOIN stage s ON r.stage_id = s.stage_id
WHERE r.rank <= 10
ORDER BY rd.team_name, s.day, r.rank;

CREATE OR REPLACE VIEW rider_top10_by_type AS
SELECT 
    r.bib,
    rd.rider_name,
    rd.team_name,
    s.type,
    COUNT(*) AS top10_count
FROM results r
JOIN stage s ON r.stage_id = s.stage_id
JOIN rider rd ON r.bib = rd.bib
WHERE r.rank <= 10
GROUP BY r.bib, rd.rider_name, rd.team_name, s.type
ORDER BY rd.rider_name, s.type;

CREATE OR REPLACE VIEW team_top10_by_type AS
SELECT 
    rd.team_name,
    s.type AS stage_type,
    COUNT(*) AS top10_count
FROM results r
JOIN rider rd ON r.bib = rd.bib
JOIN stage s ON r.stage_id = s.stage_id
WHERE r.rank <= 10
GROUP BY rd.team_name, s.type

CREATE OR REPLACE VIEW team_depth_overall AS
SELECT 
    t.team_name,
    c.country_name AS team_country,
    COUNT(DISTINCT r.bib) AS rider_count
FROM team t
JOIN rider r ON t.team_name = r.team_name
LEFT JOIN country c ON t.ISO = c.ISO
GROUP BY t.team_name, c.country_name
ORDER BY rider_count DESC, t.team_name;

CREATE OR REPLACE VIEW team_depth_detailed AS
SELECT 
    t.team_name,
    c_team.country_name AS team_country,
    r.bib,
    r.rider_name,
    c_rider.country_name AS rider_country,
    r.dob
FROM rider r
JOIN team t ON r.team_name = t.team_name
LEFT JOIN country c_team ON t.ISO = c_team.ISO
LEFT JOIN country c_rider ON r.ISO_rider = c_rider.ISO
ORDER BY t.team_name, r.rider_name;


CREATE OR REPLACE FUNCTION calculate_age(dob DATE, target_date DATE)
RETURNS INTEGER AS $$
DECLARE 
    years INTEGER;
BEGIN
    years := EXTRACT(YEAR FROM target_date) - EXTRACT(YEAR FROM dob);
    IF (EXTRACT(MONTH FROM target_date) < EXTRACT(MONTH FROM dob))
        OR (EXTRACT(MONTH FROM target_date) = EXTRACT(MONTH FROM dob)
            AND EXTRACT(DAY FROM target_date) < EXTRACT(DAY FROM dob)) 
    THEN
        years := years - 1;
    END IF;

    RETURN years;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE VIEW rider_summary AS
WITH base_gc AS (
    SELECT 
        r.bib,
        r.rider_name,
        r.team_name,
        SUM(res.full_time - res.bonus + res.penalty) AS total_adjusted_time
    FROM results res
    JOIN rider r ON res.bib = r.bib
    GROUP BY r.bib, r.rider_name, r.team_name
),
young_riders AS (
    SELECT 
        r.bib
    FROM rider r
    CROSS JOIN (SELECT MIN(day) AS first_day FROM stage) s
    WHERE calculate_age(r.dob, s.first_day) < 16
),
type_gc AS (
    SELECT 
        r.bib,
        s.type,
        SUM(res.full_time - res.bonus + res.penalty) AS type_time
    FROM results res
    JOIN rider r ON res.bib = r.bib
    JOIN stage s ON res.stage_id = s.stage_id
    GROUP BY r.bib, s.type
),
overall_ranked AS (
    SELECT 
        bib,
        RANK() OVER (ORDER BY total_adjusted_time ASC) AS overall_rank,
        total_adjusted_time
    FROM base_gc
),
young_ranked AS (
    SELECT 
        bg.bib,
        RANK() OVER (ORDER BY bg.total_adjusted_time ASC) AS young_rank
    FROM base_gc bg
    JOIN young_riders y ON bg.bib = y.bib
),
mountain_ranked AS (
    SELECT 
        bib,
        RANK() OVER (ORDER BY type_time ASC) AS mountain_rank
    FROM type_gc
    WHERE LOWER(type) LIKE '%mountain%'
),
itt_ranked AS (
    SELECT 
        bib,
        RANK() OVER (ORDER BY type_time ASC) AS itt_rank
    FROM type_gc
    WHERE LOWER(type) LIKE '%itt%'
),
hilly_ranked AS (
    SELECT 
        bib,
        RANK() OVER (ORDER BY type_time ASC) AS hilly_rank
    FROM type_gc
    WHERE LOWER(type) LIKE '%hill%'
),
flat_ranked AS (
    SELECT 
        bib,
        RANK() OVER (ORDER BY type_time ASC) AS flat_rank
    FROM type_gc
    WHERE LOWER(type) LIKE '%flat%'
)
SELECT 
    r.bib,
    r.rider_name,
    r.team_name,
    o.overall_rank,
    y.young_rank,
    m.mountain_rank,
    i.itt_rank,
    h.hilly_rank,
    f.flat_rank
FROM rider r
LEFT JOIN overall_ranked o ON r.bib = o.bib
LEFT JOIN young_ranked y ON r.bib = y.bib
LEFT JOIN mountain_ranked m ON r.bib = m.bib
LEFT JOIN itt_ranked i ON r.bib = i.bib
LEFT JOIN hilly_ranked h ON r.bib = h.bib
LEFT JOIN flat_ranked f ON r.bib = f.bib
ORDER BY o.overall_rank NULLS LAST;-- SCHEMA: Task3_view

-- DROP SCHEMA IF EXISTS "Task3_view" ;

CREATE SCHEMA IF NOT EXISTS "Task3_view"
    AUTHORIZATION postgres;

COMMENT ON SCHEMA "Task3_view"
    IS 'for building Tableau';

DROP VIEW IF EXISTS gc_times CASCADE;
DROP VIEW IF EXISTS gc_final CASCADE;
DROP VIEW IF EXISTS gc_ranked CASCADE;


CREATE OR REPLACE VIEW gc_times AS
SELECT
    r.bib,
    r.rider_name,
    t.team_name,
    s.stage_id,
    s.day,
    SUM(res.full_time - res.bonus + res.penalty)
        OVER (PARTITION BY r.bib ORDER BY s.day)::NUMERIC AS gc_actual,
    SUM(res.full_time + res.penalty)
        OVER (PARTITION BY r.bib ORDER BY s.day)::NUMERIC AS gc_without_bonus,
    SUM(res.full_time - res.bonus)
        OVER (PARTITION BY r.bib ORDER BY s.day)::NUMERIC AS gc_without_penalty,
    SUM(res.bonus)
        OVER (PARTITION BY r.bib ORDER BY s.day)::NUMERIC AS cumulative_bonus,
    SUM(res.penalty)
        OVER (PARTITION BY r.bib ORDER BY s.day)::NUMERIC AS cumulative_penalty
FROM results res
JOIN rider r ON res.bib = r.bib
JOIN team t ON r.team_name = t.team_name
JOIN stage s ON res.stage_id = s.stage_id
ORDER BY r.bib, s.day;

SELECT * FROM gc_times;
-- WHERE gc_actual <> gc_no_penalty;


-- final GC
CREATE OR REPLACE VIEW gc_final AS
WITH RankedGC AS(
	SELECT *,
	ROW_NUMBER() OVER (PARTITION BY bib ORDER BY stage_id DESC) as rn
	FROM gc_times
)
SELECT
    bib,
    rider_name,
    team_name,
    gc_actual,
    gc_without_penalty,
    gc_without_bonus,
    cumulative_bonus,
    cumulative_penalty
FROM RANKEDGC
WHERE rn = 1;

SELECT * FROM gc_final
-- WHERE gc_actual <> gc_no_bonus OR gc_actual <> gc_no_penalty
ORDER BY bib;



-- Add ranks
CREATE OR REPLACE VIEW gc_ranked AS
SELECT
    *,
    RANK() OVER (ORDER BY gc_actual ASC) AS rank_actual,
    RANK() OVER (ORDER BY gc_without_penalty ASC) AS rank_without_penalty,
    RANK() OVER (ORDER BY gc_without_bonus ASC) AS rank_without_bonus
FROM gc_final;

SELECT * FROM gc_ranked
ORDER BY rank_actual, rank_without_penalty, rank_without_bonus;


---------------------------------------------------------
--------------------- E9 --------------------------------

DROP VIEW IF EXISTS rider_gc CASCADE;
DROP VIEW IF EXISTS gc_rank CASCADE;
DROP VIEW IF EXISTS nation_stage_summary CASCADE;
DROP VIEW IF EXISTS nation_outcomes CASCADE;

CREATE VIEW rider_gc AS
SELECT 
    r.bib,
    r.rider_name,
    r.ISO_rider,
    SUM(re.full_time + COALESCE(re.penalty,0) - COALESCE(re.bonus,0)) AS total_time
FROM results re
JOIN rider r ON re.bib = r.bib
GROUP BY r.bib, r.rider_name, r.ISO_rider;

CREATE VIEW gc_rank AS
SELECT 
    bib,
    rider_name,
    ISO_rider,
    total_time,
    RANK() OVER (ORDER BY total_time ASC) AS gc_rank
FROM rider_gc;

CREATE VIEW nation_stage_summary AS
SELECT 
    c.country_name,
	re.stage_id,
    COUNT(CASE WHEN re.rank = 1 THEN 1 END) AS stage_wins,
    COUNT(CASE WHEN re.rank <= 3 THEN 1 END) AS stage_podiums
FROM results re
JOIN rider r ON re.bib = r.bib
JOIN country c ON r.ISO_rider = c.ISO
GROUP BY c.country_name, re.stage_id;

CREATE VIEW nation_outcomes AS
SELECT
	c.ISO,
    c.country_name,
	s.day,
    MIN(g.gc_rank) AS best_gc_rank,
    COALESCE(SUM(ns.stage_wins), 0) AS total_wins,
    COALESCE(SUM(ns.stage_podiums), 0) AS total_podiums
FROM gc_rank g
JOIN country c ON g.ISO_rider = c.ISO
LEFT JOIN nation_stage_summary ns ON c.country_name = ns.country_name
LEFT JOIN stage s ON ns.stage_id = s.stage_id
GROUP BY c.country_name, c.ISO, s.day;

select * from nation_outcomes;

---------------------------------------------------------
--------------------- E10 --------------------------------
DROP VIEW IF EXISTS gc_timeline CASCADE;

CREATE VIEW gc_timeline AS
WITH CumulativeData AS (
    -- Step 1: Calculate cumulative_time for every rider
    SELECT
        r.bib,
        rd.rider_name,
        rd.team_name,
        s.stage_id,
        s.day,
        s.type AS stage_type,
        (r.full_time - COALESCE(r.bonus, 0) + COALESCE(r.penalty, 0)) AS adjusted_time,
        
        SUM(r.full_time - COALESCE(r.bonus, 0) + COALESCE(r.penalty, 0))
            OVER (PARTITION BY r.bib ORDER BY s.day) AS cumulative_time
            
    FROM results r
    JOIN rider rd ON rd.bib = r.bib
    JOIN stage s ON s.stage_id = r.stage_id
)
-- Step 2: Select from the CTE and apply the RANK() function
SELECT
    bib,
    rider_name,
    team_name,
    stage_id,
    day,
    stage_type,
    adjusted_time,
    cumulative_time,
    
    -- This is now valid because cumulative_time is a pre-calculated column
    RANK() OVER (
        PARTITION BY stage_id 
        ORDER BY cumulative_time ASC
    ) AS gc_rank
    
FROM CumulativeData;

SELECT * FROM gc_timeline;
---------------------------------------------------------
--------------------- E11 --------------------------------
CREATE VIEW itt_stage_winners AS
SELECT 
	s.stage_id,
	s.day AS stage_day,
	s.type AS stage_type,
	s.length AS distance_km,
	s.start_location,
	s.finish_location,
	r.rider_name AS winner_name,
	t.team_name AS winner_team,
	c.country_name AS winner_country
FROM results re
JOIN stage s
	ON re.stage_id = s.stage_id
JOIN rider r
	ON re.bib = r.bib
LEFT JOIN team t
	ON r.team_name = t.team_name
LEFT JOIN country c
	ON r.ISO_rider = c.ISO
WHERE re.rank = 1
ORDER BY s.day;

SELECT * FROM itt_stage_winners;
