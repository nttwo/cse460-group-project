

--reset the indexes
DROP INDEX IF EXISTS idx_inspection_grade_date;
DROP INDEX IF EXISTS idx_citation_violation_id;
DROP INDEX IF EXISTS idx_building_zip;
DROP INDEX IF EXISTS idx_restaurant_building;

ANALYZE;

--restaurants that received a 'C' grade in 2026
EXPLAIN ANALYZE
SELECT r.camis, r.dba, i.inspection_date, i.score, i.grade, ea.action
FROM inspection i
JOIN restaurant r ON i.camis = r.camis
JOIN enforcement_action ea ON i.action_id = ea.action_id
WHERE i.grade = 'C'
  AND i.inspection_date >= '2026-01-01'
ORDER BY i.inspection_date DESC;

--critical citations for violation 03I
EXPLAIN ANALYZE
SELECT r.camis, r.dba, i.inspection_date, i.score, c.critical_flag
FROM citation c
JOIN violation v ON c.violation_id = v.violation_id
JOIN inspection i ON c.inspection_id = i.inspection_id
JOIN restaurant r ON i.camis = r.camis
WHERE v.violation_code = '03I'
  AND c.critical_flag = 'Critical'
ORDER BY i.inspection_date DESC
LIMIT 50;

--all restaurants and their cuisines in ZIP code 10456
EXPLAIN ANALYZE
SELECT r.camis, r.dba, cu.cuisine_description, b.building, b.street, b.zip_code
FROM building b
JOIN restaurant r ON b.building_id = r.building_id
LEFT JOIN cuisine cu ON r.cuisine_id = cu.cuisine_id
WHERE b.zip_code = '10456'
ORDER BY r.dba;


--composite B tree index for equality on grade
CREATE INDEX idx_inspection_grade_date ON inspection (grade, inspection_date);

-- b tree index on citation(violation_id) since PK is (inspection_id, violation_id)
CREATE INDEX idx_citation_violation_id ON citation (violation_id);

--b tree indexes for zip code lookup and restaurant to building foreign key join
CREATE INDEX idx_building_zip ON building (zip_code);
CREATE INDEX idx_restaurant_building ON restaurant (building_id);

ANALYZE;
--queries after indexing
--query 1
EXPLAIN ANALYZE
SELECT r.camis, r.dba, i.inspection_date, i.score, i.grade, ea.action
FROM inspection i
JOIN restaurant r ON i.camis = r.camis
JOIN enforcement_action ea ON i.action_id = ea.action_id
WHERE i.grade = 'C'
  AND i.inspection_date >= '2026-01-01'
ORDER BY i.inspection_date DESC;

--query 2
EXPLAIN ANALYZE
SELECT r.camis, r.dba, i.inspection_date, i.score, c.critical_flag
FROM citation c
JOIN violation v ON c.violation_id = v.violation_id
JOIN inspection i ON c.inspection_id = i.inspection_id
JOIN restaurant r ON i.camis = r.camis
WHERE v.violation_code = '03I'
  AND c.critical_flag = 'Critical'
ORDER BY i.inspection_date DESC
LIMIT 50;

--query 3
EXPLAIN ANALYZE
SELECT r.camis, r.dba, cu.cuisine_description, b.building, b.street, b.zip_code
FROM building b
JOIN restaurant r ON b.building_id = r.building_id
LEFT JOIN cuisine cu ON r.cuisine_id = cu.cuisine_id
WHERE b.zip_code = '10456'
ORDER BY r.dba;