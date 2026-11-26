-- To undo: run \i load.sql in psql
-- INSERT--
-- Q1 INSERT: the inspection
INSERT INTO inspection (camis, inspection_date, inspection_type, action_id, score, grade, grade_date)
VALUES (50164639, '2026-11-20', 'Cycle Inspection / Initial Inspection', 5, 12, 'A', '2026-11-20');

-- Q2 INSERT: violation the inspector found
INSERT INTO citation (inspection_id, violation_id, critical_flag)
VALUES ((SELECT inspection_id FROM inspection
         WHERE camis = 50164639 AND inspection_date = '2026-11-20'
           AND inspection_type = 'Cycle Inspection / Initial Inspection'),
        (SELECT violation_id FROM violation WHERE violation_code = '10F'),
        'Not Critical');

SELECT r.dba, i.inspection_date, i.score, i.grade, v.violation_code, c.critical_flag
FROM restaurant r
JOIN inspection i ON r.camis = i.camis
JOIN citation   c ON i.inspection_id = c.inspection_id
JOIN violation  v ON c.violation_id = v.violation_id
WHERE r.camis = 50164639;


--UPDATE ---
-- Before
SELECT r.camis, r.dba, r.phone, c.cuisine_description
FROM restaurant r
LEFT JOIN cuisine c ON r.cuisine_id = c.cuisine_id
WHERE r.camis IN (50045348, 50164639);

-- Q3 UPDATE: a restaurant changes its phone number
UPDATE restaurant
SET phone = '2125550123'
WHERE camis = 50045348;

-- Q4 UPDATE: fill in missing cuisine
UPDATE restaurant
SET cuisine_id = (SELECT cuisine_id FROM cuisine
                  WHERE cuisine_description = 'Bakery Products/Desserts')
WHERE camis = 50164639;
-- After
SELECT r.camis, r.dba, r.phone, c.cuisine_description
FROM restaurant r
LEFT JOIN cuisine c ON r.cuisine_id = c.cuisine_id
WHERE r.camis IN (50045348, 50164639);


--SELECT--
-- Q5 SELECT: inspection history of a restaurant
SELECT r.dba, i.inspection_date, i.inspection_type, i.score, i.grade
FROM restaurant r
JOIN inspection i ON r.camis = i.camis
WHERE r.camis = 50045348
ORDER BY i.inspection_date DESC;

-- Q6 SELECT: Which boroughs have the most critical violations
SELECT n.boro, COUNT(*) AS critical_citations
FROM citation c
JOIN inspection i                  ON c.inspection_id = i.inspection_id
JOIN restaurant r                  ON i.camis = r.camis
JOIN building b                    ON r.building_id = b.building_id
JOIN neighborhood_administration n ON b.nta = n.nta
WHERE c.critical_flag = 'Critical'
GROUP BY n.boro
ORDER BY critical_citations DESC;

-- Q7 SELECT: Which violations are cited most often
SELECT v.violation_code,
       LEFT(v.violation_description, 50) AS description,
       COUNT(*) AS times_cited
FROM citation c
JOIN violation v ON c.violation_id = v.violation_id
GROUP BY v.violation_code, v.violation_description
HAVING COUNT(*) >= 10000
ORDER BY times_cited DESC;

-- Q8 SELECT: Which restaurants have been closed/ re-closed by the health dept
SELECT r.camis, r.dba, c.cuisine_description
FROM restaurant r
LEFT JOIN cuisine c ON r.cuisine_id = c.cuisine_id
WHERE r.camis IN (SELECT i.camis
                  FROM inspection i
                  JOIN enforcement_action a ON i.action_id = a.action_id
                  WHERE a.action = 'Establishment re-closed by DOHMH.')
ORDER BY r.dba
LIMIT 10;


-- DELETE--

-- Q9 DELETE: a violation is dismissed at a hearing
DELETE FROM citation
WHERE inspection_id = (SELECT inspection_id FROM inspection
                       WHERE camis = 50164639 AND inspection_date = '2026-11-20'
                         AND inspection_type = 'Cycle Inspection / Initial Inspection')
  AND violation_id = (SELECT violation_id FROM violation WHERE violation_code = '10F');

-- Before Q10
SELECT (SELECT COUNT(*) FROM inspection WHERE camis = 50045348) AS inspections,
       (SELECT COUNT(*) FROM citation c JOIN inspection i ON c.inspection_id = i.inspection_id
        WHERE i.camis = 50045348) AS citations;

-- Q10 DELETE: Mrestaurant closes for good, and CASCADE in action
DELETE FROM restaurant WHERE camis = 50045348;

-- After Q10
SELECT (SELECT COUNT(*) FROM inspection WHERE camis = 50045348) AS inspections,
       (SELECT COUNT(*) FROM citation c JOIN inspection i ON c.inspection_id = i.inspection_id
        WHERE i.camis = 50045348) AS citations;

--Q11 SELECT: from phase 1, A Queens supervisor wants restaurants whose latest inspection scored 28+ and had at least one critical violation, worst first. 622 in total; top 10 shown.
SELECT r.camis, r.dba, i.inspection_date, i.score
FROM restaurant r
JOIN building b                    ON r.building_id = b.building_id
JOIN neighborhood_administration n ON b.nta = n.nta
JOIN inspection i                  ON r.camis = i.camis
WHERE n.boro = 'Queens'
  AND i.score >= 28
  AND i.inspection_date = (SELECT MAX(i2.inspection_date)
                           FROM inspection i2
                           WHERE i2.camis = r.camis)
  AND i.inspection_id IN (SELECT c.inspection_id
                          FROM citation c
                          WHERE c.critical_flag = 'Critical')
ORDER BY i.score DESC
LIMIT 10;