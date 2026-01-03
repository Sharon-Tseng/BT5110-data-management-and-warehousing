DROP TABLE IF EXISTS riders;
DROP TABLE IF EXISTS individual_results;
DROP TABLE IF EXISTS exits;

CREATE TABLE IF NOT EXISTS riders (
    bib INT,
    rider_name VARCHAR,
    dob DATE,
    team VARCHAR,
    rider_country_code VARCHAR,
    rider_country_name VARCHAR,
    team_country_code VARCHAR,
    team_country_name VARCHAR
);

COPY riders
FROM 'C:\Program Files\PostgreSQL\17\data\BT5110proj\riders.csv'
DELIMITER ','
CSV HEADER;

SELECT * FROM riders;


CREATE TABLE IF NOT EXISTS individual_results (
    day DATE,
    rider INT,
    rank INT,
    time INT,
    bonus INT,
    penalty INT,
    start_location VARCHAR,
    start_country_code VARCHAR,
    start_country_name VARCHAR,
    finish_location VARCHAR,
    finish_country_code VARCHAR,
    finish_country_name VARCHAR,
    length FLOAT,
    type VARCHAR,
    name VARCHAR,
    team VARCHAR
);

COPY individual_results
FROM 'C:\Program Files\PostgreSQL\17\data\BT5110proj\individual_results.csv'
DELIMITER ','
CSV HEADER;

SELECT * FROM individual_results;

CREATE TABLE IF NOT EXISTS exits (
    bib VARCHAR,
    name VARCHAR,
    stage INT,
    reason VARCHAR
);

COPY exits
FROM 'C:\Program Files\PostgreSQL\17\data\BT5110proj\exits.csv'
DELIMITER ','
CSV HEADER;

SELECT * FROM exits;

----------------------------create tables----------------------------------------
DROP TABLE IF EXISTS country CASCADE;
DROP TABLE IF EXISTS team CASCADE;
DROP TABLE IF EXISTS rider CASCADE;
DROP TABLE IF EXISTS location CASCADE;
DROP TABLE IF EXISTS stage CASCADE;
DROP TABLE IF EXISTS results CASCADE;
DROP TABLE IF EXISTS "exit" CASCADE;

-- All tables below are in 3NF, since every non-trivial functional dependency has a superkey determinant

-- Create Country table (PK: ISO; unique ISO + country_name to avoid duplicates)
-- FD: ISO → country_name
CREATE TABLE country (
    ISO VARCHAR(3) PRIMARY KEY,
    country_name VARCHAR
);

-- Create Team table (PK: team_name; FK: ISO -> country.ISO)
-- FD: team_name → ISO
CREATE TABLE team (
    team_name VARCHAR PRIMARY KEY,
    ISO VARCHAR(3) NOT NULL,
    FOREIGN KEY (ISO) REFERENCES country(ISO) ON UPDATE CASCADE ON DELETE CASCADE
);

-- Create Rider table (PK: bib; FK: team_name -> team.team_name (valid due to unique_team_name))
-- FD: bib → {rider_name, team_name, dob, ISO_rider}
CREATE TABLE rider (
    bib INT PRIMARY KEY,
    rider_name VARCHAR NOT NULL,
    team_name VARCHAR NOT NULL,
	dob DATE,
	ISO_rider VARCHAR, -- Record rider with no country data, rider_iso may not be the same country as the team_iso
    FOREIGN KEY (team_name) REFERENCES team(team_name) ON UPDATE CASCADE ON DELETE CASCADE,
	FOREIGN KEY (ISO_rider) REFERENCES country(ISO) ON UPDATE CASCADE ON DELETE CASCADE
);


-- Create Location table (FK: ISO -> country.ISO; unique location name)
-- FD: location_name → ISO
CREATE TABLE IF NOT EXISTS location(
    location_name VARCHAR PRIMARY KEY,
    ISO VARCHAR(3) NOT NULL,
    FOREIGN KEY (ISO) REFERENCES country(ISO)
);

-- Create Stage table (PK: stage_id; FKs -> location; ordered by stage day)
-- FD: stage_id → {day, type, start_location, finish_location, length}
CREATE TABLE IF NOT EXISTS stage(
    stage_id SERIAL PRIMARY KEY,
    day DATE NOT NULL,
    type VARCHAR NOT NULL,
    start_location VARCHAR NOT NULL,
    finish_location VARCHAR NOT NULL,
	length NUMERIC(10,1) 
		NOT NULL
		CHECK (length >= 0),
    FOREIGN KEY (start_location) REFERENCES location (location_name) ON UPDATE CASCADE ON DELETE CASCADE,
    FOREIGN KEY (finish_location) REFERENCES location (location_name) ON UPDATE CASCADE ON DELETE CASCADE
);

-- Create Results table (PK: bib + stage_id; FKs -> rider, stage; stores rider stage performance)
-- FD: {bib, stage_id} → {full_time, bonus, penalty, rank}
CREATE TABLE IF NOT EXISTS results(
	bib INT,
	stage_id INT NOT NULL, 
	full_time INT 
		NOT NULL 
		CHECK (full_time >= 0),
	bonus INT 
		NOT NULL
		CHECK (bonus >= 0),
	penalty INT 
		NOT NULL
		CHECK (penalty >= 0),
	rank INT 
		NOT NULL
		CHECK (rank > 0),
	PRIMARY KEY (bib, stage_id),
	FOREIGN KEY (bib) REFERENCES rider(bib) 
	ON UPDATE CASCADE ON DELETE CASCADE,
	FOREIGN KEY (stage_id) REFERENCES stage(stage_id)
	ON UPDATE CASCADE ON DELETE CASCADE
);

-- Create Exit table (PK: bib; FKs -> rider, stage; records rider withdrawals)
-- FD: bib → {stage_id, reason}
CREATE TABLE IF NOT EXISTS "exit"(
	bib INT PRIMARY KEY,
	stage_id INT NOT NULL,
	reason VARCHAR,
	FOREIGN KEY (bib) REFERENCES rider(bib) 
	ON UPDATE CASCADE ON DELETE CASCADE,
	FOREIGN KEY (stage_id) REFERENCES stage(stage_id)
	ON UPDATE CASCADE ON DELETE CASCADE
);





