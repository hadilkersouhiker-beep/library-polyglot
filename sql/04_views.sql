-- 04_views.sql | Owner: NoSQL-2

CREATE OR REPLACE VIEW v_active_loans AS
SELECT l.loan_id, m.full_name, t.name AS title, l.borrowed_on, l.due_on,
       GREATEST(0, CURRENT_DATE - l.due_on) AS days_overdue
FROM loan l
JOIN member m ON m.person_id = l.member_id
JOIN copy c   ON c.copy_id = l.copy_id
JOIN title t  ON t.title_id = c.title_id
WHERE l.returned_on IS NULL;

CREATE MATERIALIZED VIEW mv_loans_per_branch AS
SELECT b.branch_id, b.name AS branch, count(*) AS total_loans
FROM loan l
JOIN copy c   ON c.copy_id = l.copy_id
JOIN branch b ON b.branch_id = c.branch_id
GROUP BY b.branch_id, b.name;

-- Refresh after big loads: REFRESH MATERIALIZED VIEW mv_loans_per_branch;
