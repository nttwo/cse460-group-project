\encoding UTF8
\set ON_ERROR_STOP on
\i create.sql

\copy neighborhood_administration FROM '../data/neighborhood_administration.csv' CSV HEADER
\copy building                    FROM '../data/building.csv'                    CSV HEADER
\copy cuisine                     FROM '../data/cuisine.csv'                     CSV HEADER
\copy enforcement_action          FROM '../data/enforcement_action.csv'          CSV HEADER
\copy restaurant                  FROM '../data/restaurant.csv'                  CSV HEADER
\copy violation                   FROM '../data/violation.csv'                   CSV HEADER
\copy inspection                  FROM '../data/inspection.csv'                  CSV HEADER
\copy citation                    FROM '../data/citation.csv'                    CSV HEADER

SELECT setval(pg_get_serial_sequence('building', 'building_id'),           (SELECT MAX(building_id)   FROM building));
SELECT setval(pg_get_serial_sequence('cuisine', 'cuisine_id'),             (SELECT MAX(cuisine_id)    FROM cuisine));
SELECT setval(pg_get_serial_sequence('enforcement_action', 'action_id'),   (SELECT MAX(action_id)     FROM enforcement_action));
SELECT setval(pg_get_serial_sequence('violation', 'violation_id'),         (SELECT MAX(violation_id)  FROM violation));
SELECT setval(pg_get_serial_sequence('inspection', 'inspection_id'),       (SELECT MAX(inspection_id) FROM inspection));

-- Row counts
SELECT 'neighborhood_administration' AS table_name, COUNT(*) AS row_count FROM neighborhood_administration
UNION ALL SELECT 'building',           COUNT(*) FROM building
UNION ALL SELECT 'cuisine',            COUNT(*) FROM cuisine
UNION ALL SELECT 'enforcement_action', COUNT(*) FROM enforcement_action
UNION ALL SELECT 'restaurant',         COUNT(*) FROM restaurant
UNION ALL SELECT 'violation',          COUNT(*) FROM violation
UNION ALL SELECT 'inspection',         COUNT(*) FROM inspection
UNION ALL SELECT 'citation',           COUNT(*) FROM citation;
