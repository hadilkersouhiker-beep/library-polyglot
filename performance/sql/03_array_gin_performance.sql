-- 03_array_gin_performance.sql
-- Component C: Performance & Tuning (Array / GIN Index)
-- Target table : title(editions_formats TEXT[])
-- Operator     : @> (array containment) — supported natively by GIN on TEXT[].
--                Note: = ANY(...) is NOT accelerated by standard GIN on TEXT[].
--
-- Reproducibility / Reset:
-- To re-run the "Before Tuning" step from a clean un-indexed state, uncomment:
-- DROP INDEX IF EXISTS idx_title_editions_formats_gin;
-- ANALYZE title;

\echo '======================================================================'
\echo 'STEP 1: BEFORE TUNING (No GIN index on title.editions_formats)'
\echo '======================================================================'

EXPLAIN (ANALYZE, BUFFERS)
SELECT title_id, isbn, name, language, publication_year, editions_formats
FROM title
WHERE editions_formats @> ARRAY['audiobook', 'hardcover'];

\echo '======================================================================'
\echo 'STEP 2: CREATE GIN INDEX & UPDATE PLANNER STATISTICS'
\echo '======================================================================'

CREATE INDEX idx_title_editions_formats_gin
  ON title USING GIN (editions_formats);

ANALYZE title;

\echo '======================================================================'
\echo 'STEP 3: AFTER TUNING (With GIN index on title.editions_formats)'
\echo '======================================================================'

EXPLAIN (ANALYZE, BUFFERS)
SELECT title_id, isbn, name, language, publication_year, editions_formats
FROM title
WHERE editions_formats @> ARRAY['audiobook', 'hardcover'];

\echo '======================================================================'
\echo 'STEP 4: STORAGE OVERHEAD & INDEX METADATA'
\echo '======================================================================'

SELECT
  pg_size_pretty(pg_relation_size('title')) AS title_heap_size,
  pg_size_pretty(pg_relation_size('idx_title_editions_formats_gin')) AS gin_index_size,
  pg_size_pretty(pg_total_relation_size('title')) AS title_total_size,
  round(
    100.0 * pg_relation_size('idx_title_editions_formats_gin')
    / NULLIF(pg_relation_size('title'), 0),
    2
  ) AS gin_pct_of_heap;

-- Cleanup / reset option (uncomment if you want to revert after benchmarking):
-- DROP INDEX IF EXISTS idx_title_editions_formats_gin;
-- ANALYZE title;
