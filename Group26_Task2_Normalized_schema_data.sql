-------------- Fill in Country table (PK: ISO; unique ISO + country_name to avoid duplicates)
INSERT INTO country (ISO, country_name)
SELECT DISTINCT rider_country_code, rider_country_name
FROM riders
WHERE 
	rider_country_code <> 'NULL'
	AND rider_country_code IS NOT NULL
UNION
SELECT DISTINCT team_country_code, team_country_name
FROM riders
WHERE team_country_code <> 'NULL'
	  AND team_country_code IS NOT NULL;

SELECT * FROM country;


-- Fill in Team table (PK: team_id; UNIQUE team_name; FK: ISO -> country.ISO)
INSERT INTO team (team_name, ISO)
SELECT 
    r.team,
    r.team_country_code
FROM riders r
WHERE 
    r.team IS NOT NULL 
    AND r.team_country_code IS NOT NULL 
    AND r.team_country_code <> 'NULL'
    AND EXISTS (SELECT 1 FROM country c WHERE c.ISO = r.team_country_code)
GROUP BY r.team, r.team_country_code
HAVING COUNT(r.bib) >= 1;  

SELECT * FROM team;

-- Fill in Rider table (PK: bib; FK: team_name -> team.team_name (valid due to unique_team_name))
INSERT INTO rider (bib, rider_name, team_name, dob, ISO_rider)
SELECT DISTINCT
    r.bib,
    r.rider_name,
    r.team,
    r.dob,
	NULLIF(TRIM(r.rider_country_code),'NULL')
FROM riders r
WHERE 
    r.bib IS NOT NULL;

SELECT * FROM rider
ORDER BY bib;


-- Fill in Location table (FK: ISO -> country.ISO; unique location name)
INSERT INTO location(location_name, ISO)
SELECT DISTINCT start_location, start_country_code
FROM individual_results
WHERE
	start_country_code <> 'NULL'
	AND start_country_code IS NOT NULL
UNION
SELECT DISTINCT finish_location, finish_country_code
FROM individual_results
WHERE
	finish_country_code <> 'NULL'
	AND finish_country_code IS NOT NULL;

SELECT * FROM location;


-- Fill in Stage table (PK: stage_id; FKs -> location; ordered by stage day)
INSERT INTO stage (day, type, start_location, finish_location,length)
SELECT DISTINCT day, type, start_location, finish_location,length
FROM individual_results
ORDER BY day;

SELECT * FROM stage;


-- Fill in Results table (PK: bib + stage_id; FKs -> rider, stage; stores rider stage performance)
INSERT INTO results (bib, stage_id, full_time, bonus, penalty, rank)
SELECT DISTINCT
	ir.rider AS bib,
	s.stage_id AS stage_id,
	ir.time AS full_time,
	ir.bonus AS bonus,
	ir.penalty AS penalty,
	ir.rank AS rank
FROM individual_results AS ir
JOIN stage AS s 
	ON ir.day = s.day 
	AND ir.start_location = s.start_location 
	AND ir.finish_location = s.finish_location;

SELECT rank, bib, stage_id, full_time, bonus, penalty FROM results
ORDER BY rank;


-- Fill in Exit table (PK: bib + stage_id; FKs -> rider, stage; records rider withdrawals)
INSERT INTO "exit" (bib, stage_id, reason)
SELECT DISTINCT
	CAST (e.bib AS INT) AS bib,
	e.stage AS stage_id,
	e.reason
FROM exits AS e;

SELECT * FROM exit
ORDER BY bib,stage_id;