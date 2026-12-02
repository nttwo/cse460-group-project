-- Needs procedure.sql first (uses add_inspection) and the trigger from create.sql.

-- = TRIGGER =
-- Check the trigger exists (expect 1 row)
SELECT tgname FROM pg_trigger WHERE tgname = 'validate_inspection_before_insert';

--= TRANSACTION =--
-- T1 works
BEGIN;

CALL add_inspection(50166923, '2026-11-25', 'Cycle Inspection / Re-inspection',
                    5, 10, 'A', '10F', 'Not Critical');

CALL add_inspection(50149918, '2026-11-25', 'Cycle Inspection / Re-inspection',
                    5, 12, 'A', '08A', 'Not Critical');

COMMIT;

-- T1 check: expect 2 rows
SELECT r.dba, i.inspection_date, i.score, i.grade, v.violation_code
FROM restaurant r
JOIN inspection i ON r.camis = i.camis
JOIN citation   c ON i.inspection_id = c.inspection_id
JOIN violation  v ON c.violation_id = v.violation_id
WHERE r.camis IN (50166923, 50149918) AND i.inspection_date = '2026-11-25';


-- T2 fails
BEGIN;

CALL add_inspection(50162641, '2026-11-26', 'Cycle Inspection / Re-inspection',
                    5, 9, 'A', '10F', 'Not Critical');
-- -> CALL (works so far)

CALL add_inspection(50077942, '2026-11-26', 'Cycle Inspection / Re-inspection',
                    5, -5, NULL, '04L', 'Critical');
-- -> ERROR: Inspection score (-5) cannot be negative

SELECT COUNT(*) FROM inspection;
-- -> ERROR: current transaction is aborted, commands ignored until end of transaction block

ROLLBACK;

-- T2 check: expect 0 | 0
SELECT (SELECT COUNT(*) FROM inspection WHERE inspection_date = '2026-11-26') AS inspections,
       (SELECT COUNT(*) FROM citation c JOIN inspection i ON c.inspection_id = i.inspection_id
        WHERE i.inspection_date = '2026-11-26') AS citations;
