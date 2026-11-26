
CREATE OR REPLACE FUNCTION critical_count(p_camis BIGINT)
RETURNS INT
LANGUAGE plpgsql
AS
$$
DECLARE crit_count INTEGER;
BEGIN
    SELECT COUNT(*)
    INTO crit_count
    FROM citation c
    JOIN inspection i ON c.inspection_id = i.inspection_id
    WHERE i.camis = p_camis
      AND c.critical_flag = 'Critical';

    RETURN crit_count;
END;$$;

-- F1: one restaurant (BURMESE HUT, the worst score in Q11)
SELECT critical_count(50147140);

-- F2: use the function inside a normal query, top 5 restaurants in Queens from Q11
SELECT r.camis, r.dba, critical_count(r.camis) AS critical_violations
FROM restaurant r
WHERE r.camis IN (50147140, 50166923, 50149918, 50162641, 50077942)
ORDER BY critical_violations DESC;