
\echo '=== 1. ROW COUNTS (the five main tables) ==='
SELECT 'loan'        AS table_name, count(*) AS row_count FROM loan
UNION ALL SELECT 'reservation', count(*) FROM reservation
UNION ALL SELECT 'copy',        count(*) FROM copy
UNION ALL SELECT 'title',       count(*) FROM title
UNION ALL SELECT 'member',      count(*) FROM ONLY member   -- ONLY: member inherits from person
ORDER BY row_count DESC;

\echo '=== 2. TABLE + INDEX SIZES (baseline before tuning) ==='
SELECT relname AS table_name,
       pg_size_pretty(pg_table_size(oid))   AS table_size,
       pg_size_pretty(pg_indexes_size(oid)) AS indexes_size
FROM pg_class
WHERE relname IN ('loan','reservation','copy','title','member')
  AND relkind = 'r'
ORDER BY pg_total_relation_size(oid) DESC;

\echo '=== 3. EXISTING INDEXES (what is already there before we add ours) ==='
SELECT tablename, indexname, indexdef
FROM pg_indexes
WHERE tablename IN ('loan','reservation','copy','title','member')
ORDER BY tablename, indexname;

\echo '=== 4. LOAN: date range, returned vs active ==='
SELECT min(borrowed_on) AS first_loan,
       max(borrowed_on) AS last_loan,
       count(*) FILTER (WHERE returned_on IS NULL)     AS active_loans,
       count(*) FILTER (WHERE returned_on IS NOT NULL) AS returned_loans
FROM loan;

\echo '=== 5. LOAN: distribution per member (are loans spread evenly?) ==='
SELECT min(c) AS min_loans, round(avg(c),1) AS avg_loans, max(c) AS max_loans,
       count(*) AS members_with_loans
FROM (SELECT member_id, count(*) c FROM loan GROUP BY member_id) s;

\echo '=== 6. LOAN: loans for member 1 (this is the value Query 1 will search) ==='
SELECT count(*) AS loans_of_member_1 FROM loan WHERE member_id = 1;

\echo '=== 7. RESERVATION: distribution by status ==='
SELECT status, count(*) AS n,
       round(100.0 * count(*) / sum(count(*)) OVER (), 1) AS pct
FROM reservation GROUP BY status ORDER BY n DESC;

\echo '=== 8. RESERVATION: most reserved titles (good values for Query 2) ==='
SELECT title_id, count(*) AS n_reservations,
       count(*) FILTER (WHERE status = 'pending') AS pending
FROM reservation GROUP BY title_id
ORDER BY n_reservations DESC, title_id LIMIT 5;

\echo '=== 9. TITLE: language + category distribution ==='
SELECT language, count(*) FROM title GROUP BY language ORDER BY 2 DESC;
SELECT category_id, count(*) FROM title GROUP BY category_id ORDER BY category_id;

\echo '=== 10. editions_formats (ARRAY column used by Query 3 / GIN) ==='
-- 10a. no NULL or empty arrays
SELECT count(*) FILTER (WHERE editions_formats IS NULL)                 AS null_arrays,
       count(*) FILTER (WHERE cardinality(editions_formats) = 0)        AS empty_arrays,
       min(cardinality(editions_formats))                               AS min_len,
       max(cardinality(editions_formats))                               AS max_len
FROM title;

-- 10b. how many titles contain each format (selectivity!)
SELECT fmt, count(*) AS titles_with_format,
       round(100.0 * count(*) / (SELECT count(*) FROM title), 1) AS pct_of_titles
FROM title, unnest(editions_formats) AS fmt
GROUP BY fmt ORDER BY titles_with_format DESC;

-- 10c. the exact predicate GIN will accelerate
SELECT count(*) AS titles_with_audiobook
FROM title WHERE editions_formats @> ARRAY['audiobook'];

\echo '=== 11. INTEGRITY: orphan rows (all must be 0) ==='
SELECT 'loan -> member'       AS check_name, count(*) AS orphans FROM loan l
  LEFT JOIN ONLY member m ON m.person_id = l.member_id WHERE m.person_id IS NULL
UNION ALL
SELECT 'loan -> copy', count(*) FROM loan l
  LEFT JOIN copy c ON c.copy_id = l.copy_id WHERE c.copy_id IS NULL
UNION ALL
SELECT 'reservation -> title', count(*) FROM reservation r
  LEFT JOIN title t ON t.title_id = r.title_id WHERE t.title_id IS NULL
UNION ALL
SELECT 'copy -> title', count(*) FROM copy c
  LEFT JOIN title t ON t.title_id = c.title_id WHERE t.title_id IS NULL;

\echo '=== 12. VERDICT: is loan big enough? (target 100k - 1M rows) ==='
SELECT count(*) AS loan_rows,
       CASE WHEN count(*) >= 100000 THEN 'OK: big enough for the performance study'
            ELSE 'TOO SMALL: multiply generate_series by 10' END AS verdict
FROM loan;

-- Refresh planner statistics so EXPLAIN in the next steps is accurate
ANALYZE;
