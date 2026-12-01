CREATE OR REPLACE PROCEDURE add_inspection(
    p_camis          BIGINT,
    p_date           DATE,
    p_type           VARCHAR,
    p_action_id      INT,
    p_score          INT,
    p_grade          CHAR(1),
    p_violation_code VARCHAR,
    p_critical_flag  VARCHAR
)
LANGUAGE plpgsql
AS $$
BEGIN
    -- add the inspection
    INSERT INTO inspection (camis, inspection_date, inspection_type, action_id, score, grade, grade_date)
    VALUES (p_camis, p_date, p_type, p_action_id, p_score, p_grade, p_date);

    -- add the violation
    INSERT INTO citation (inspection_id, violation_id, critical_flag)
    VALUES ((SELECT inspection_id FROM inspection
             WHERE camis = p_camis AND inspection_date = p_date AND inspection_type = p_type),
            (SELECT violation_id FROM violation WHERE violation_code = p_violation_code),
            p_critical_flag);
END;$$;

-- P1: BURMESE HUT is re-inspected and finds one critical violation
CALL add_inspection(50147140, '2026-11-25', 'Cycle Inspection / Re-inspection',
                    5, 13, 'A', '02B', 'Critical');

-- P2: check the new inspection and its citation
SELECT r.dba, i.inspection_date, i.inspection_type, i.score, i.grade, v.violation_code, c.critical_flag
FROM restaurant r
JOIN inspection i ON r.camis = i.camis
JOIN citation   c ON i.inspection_id = c.inspection_id
JOIN violation  v ON c.violation_id = v.violation_id
WHERE r.camis = 50147140 AND i.inspection_date = '2026-11-25';

SELECT critical_count(50147140);
