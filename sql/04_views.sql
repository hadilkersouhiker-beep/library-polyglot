-- 04_views.sql

CREATE OR REPLACE VIEW v_active_loans
WITH (security_invoker = true) AS
SELECT l.loan_id, m.full_name, t.name AS title, l.borrowed_on, l.due_on,
       GREATEST(0, CURRENT_DATE - l.due_on) AS days_overdue
FROM loan l
JOIN member m ON m.person_id = l.member_id
JOIN copy c   ON c.copy_id = l.copy_id
JOIN title t  ON t.title_id = c.title_id
WHERE l.returned_on IS NULL;

CREATE MATERIALIZED VIEW mv_loans_per_branch AS
SELECT b.branch_id, b.name AS branch, count(l.loan_id) AS total_loans
FROM branch b
LEFT JOIN copy c ON c.branch_id = b.branch_id
LEFT JOIN loan l ON l.copy_id = c.copy_id
GROUP BY b.branch_id, b.name;

CREATE UNIQUE INDEX uq_mv_loans_per_branch ON mv_loans_per_branch(branch_id);

-- Refresh after big loads: REFRESH MATERIALIZED VIEW CONCURRENTLY mv_loans_per_branch;
-- SELECT * FROM v_active_loans LIMIT 10;
-- SELECT * FROM mv_loans_per_branch ORDER BY branch_id;
-- REFRESH MATERIALIZED VIEW mv_loans_per_branch;