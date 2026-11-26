DROP TABLE IF EXISTS citation, inspection, violation, restaurant,
                     enforcement_action, cuisine, building,
                     neighborhood_administration CASCADE;

CREATE TABLE neighborhood_administration (
    nta   CHAR(4)     PRIMARY KEY,
    boro  VARCHAR(13) NOT NULL
          CHECK (boro IN ('Manhattan', 'Bronx', 'Brooklyn', 'Queens', 'Staten Island'))
);

CREATE TABLE building (
    building_id      SERIAL           PRIMARY KEY,
    building         VARCHAR(10),
    street           VARCHAR(50)      NOT NULL,
    zip_code         CHAR(5),
    latitude         DOUBLE PRECISION CHECK (latitude  BETWEEN 40 AND 41.5),
    longitude        DOUBLE PRECISION CHECK (longitude BETWEEN -74.5 AND -73),
    council_district SMALLINT         CHECK (council_district BETWEEN 1 AND 51),
    nta              CHAR(4)          REFERENCES neighborhood_administration(nta)
                                      ON DELETE SET NULL,
    UNIQUE NULLS NOT DISTINCT (building, street, zip_code)
);

CREATE TABLE cuisine (
    cuisine_id          SERIAL      PRIMARY KEY,
    cuisine_description VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE enforcement_action (
    action_id SERIAL       PRIMARY KEY,
    action    VARCHAR(150) NOT NULL UNIQUE
);

CREATE TABLE restaurant (
    camis       BIGINT       PRIMARY KEY,
    dba         VARCHAR(100),
    phone       VARCHAR(15),
    cuisine_id  INTEGER      REFERENCES cuisine(cuisine_id)   ON DELETE SET NULL,
    building_id INTEGER      NOT NULL
                             REFERENCES building(building_id) ON DELETE RESTRICT
);

CREATE TABLE violation (
    violation_id          SERIAL     PRIMARY KEY,
    violation_code        VARCHAR(5) NOT NULL UNIQUE,
    violation_description TEXT       NOT NULL
);

CREATE TABLE inspection (
    inspection_id   SERIAL      PRIMARY KEY,
    camis           BIGINT      NOT NULL
                                REFERENCES restaurant(camis) ON DELETE CASCADE,
    inspection_date DATE        NOT NULL,
    inspection_type VARCHAR(80) NOT NULL,
    action_id       INTEGER     NOT NULL
                                REFERENCES enforcement_action(action_id) ON DELETE RESTRICT,
    score           SMALLINT    CHECK (score >= 0),
    grade           CHAR(1)     CHECK (grade IN ('A', 'B', 'C', 'N', 'Z', 'P')),
    grade_date      DATE,
    UNIQUE (camis, inspection_date, inspection_type)
);

CREATE TABLE citation (
    inspection_id INTEGER     REFERENCES inspection(inspection_id) ON DELETE CASCADE,
    violation_id  INTEGER     REFERENCES violation(violation_id)   ON DELETE RESTRICT,
    critical_flag VARCHAR(14) NOT NULL DEFAULT 'Not Applicable'
                  CHECK (critical_flag IN ('Critical', 'Not Critical', 'Not Applicable')),
    PRIMARY KEY (inspection_id, violation_id)
);

CREATE OR REPLACE FUNCTION check_inspection_score()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.score < 0 THEN
        RAISE EXCEPTION USING MESSAGE = 'Transaction Failed: Inspection score (' || NEW.score || ') cannot be negative.';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS validate_inspection_before_insert ON inspection;

CREATE TRIGGER validate_inspection_before_insert
BEFORE INSERT ON inspection
FOR EACH ROW
EXECUTE FUNCTION check_inspection_score();