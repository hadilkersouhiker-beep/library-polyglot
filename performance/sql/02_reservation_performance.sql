

\echo 'QUERY 2: RESERVATION (search by title_id + status)'

DROP INDEX IF EXISTS idx_reservation_title_status;
DROP INDEX IF EXISTS idx_reservation_title_status_cov;
VACUUM (ANALYZE) reservation;

SELECT title_id AS tid
FROM   reservation
GROUP  BY title_id
HAVING count(*) FILTER (WHERE status = 'pending')   > 0   -- so both queries return rows
   AND count(*) FILTER (WHERE status = 'fulfilled') > 0
ORDER  BY count(*) DESC, title_id
LIMIT  1
\gset

\echo 'STEP 0: TEST DATA (the book used for the tests)'

SELECT :tid AS tested_title_id,
       count(*)                                    AS reservations_of_this_title,
       count(*) FILTER (WHERE status = 'pending')   AS pending,
       count(*) FILTER (WHERE status = 'fulfilled') AS fulfilled
FROM   reservation
WHERE  title_id = :tid;

-- Warm the cache so BEFORE and AFTER are compared under the same conditions
\o /dev/null
SELECT * FROM reservation WHERE title_id = :tid AND status = 'fulfilled';
SELECT * FROM reservation WHERE title_id = :tid AND status = 'pending';
\o

\echo 'STEP 1: BEFORE TUNING (no index on title_id)'

\echo '--- Q2a: status = fulfilled '
EXPLAIN (ANALYZE, BUFFERS)
SELECT reservation_id, member_id, reserved_on, expires_on, status
FROM   reservation
WHERE  title_id = :tid AND status = 'fulfilled';

\echo ' Q2b: status = pending '

EXPLAIN (ANALYZE, BUFFERS)
SELECT reservation_id, member_id, reserved_on, expires_on, status
FROM   reservation
WHERE  title_id = :tid AND status = 'pending';

\echo 'STEP 2: CREATE COMPOSITE B-TREE INDEX (title_id, status) & UPDATE STATISTICS'

CREATE INDEX idx_reservation_title_status
  ON reservation (title_id, status);

VACUUM (ANALYZE) reservation;

\echo 'STEP 3: AFTER TUNING (with the composite B-tree index)'

\echo ' Q2a: status = fulfilled '
EXPLAIN (ANALYZE, BUFFERS)
SELECT reservation_id, member_id, reserved_on, expires_on, status
FROM   reservation
WHERE  title_id = :tid AND status = 'fulfilled';

\echo ' Q2b: status = pending '
EXPLAIN (ANALYZE, BUFFERS)
SELECT reservation_id, member_id, reserved_on, expires_on, status
FROM   reservation
WHERE  title_id = :tid AND status = 'pending';

\echo 'STEP 4: STORAGE OVERHEAD & WRITE COST (trade-off)'

SELECT pg_size_pretty(pg_relation_size('reservation'))                    AS table_size,
       pg_size_pretty(pg_relation_size('idx_reservation_title_status'))   AS index_size,
       round(100.0 * pg_relation_size('idx_reservation_title_status')
             / NULLIF(pg_relation_size('reservation'), 0), 2)             AS index_pct_of_table;

-- Fair comparison: both copies have the indexes reservation already had (PK + partial unique).
-- The only difference is our new index.
CREATE TEMP TABLE r_no_index (LIKE reservation INCLUDING DEFAULTS);
ALTER TABLE r_no_index ADD PRIMARY KEY (reservation_id);
CREATE UNIQUE INDEX ON r_no_index (member_id, title_id) WHERE status = 'pending';

CREATE TEMP TABLE r_with_index (LIKE reservation INCLUDING DEFAULTS);
ALTER TABLE r_with_index ADD PRIMARY KEY (reservation_id);
CREATE UNIQUE INDEX ON r_with_index (member_id, title_id) WHERE status = 'pending';
CREATE INDEX ON r_with_index (title_id, status);

\timing on
INSERT INTO r_no_index   SELECT * FROM reservation;      -- WITHOUT the new index
INSERT INTO r_with_index SELECT * FROM reservation;      -- WITH the new index
\timing off
DROP TABLE r_no_index, r_with_index;

\echo 'STEP 5 (EXTRA): COVERING INDEX (INCLUDE) -> Index Only Scan'

DROP INDEX idx_reservation_title_status;
CREATE INDEX idx_reservation_title_status_cov
  ON reservation (title_id, status)
  INCLUDE (reservation_id, member_id, reserved_on, expires_on);
VACUUM (ANALYZE) reservation;

SELECT pg_size_pretty(pg_relation_size('idx_reservation_title_status_cov')) AS covering_index_size;

\echo ' Q2a: status = fulfilled (covering index) '
EXPLAIN (ANALYZE, BUFFERS)
SELECT reservation_id, member_id, reserved_on, expires_on, status
FROM   reservation
WHERE  title_id = :tid AND status = 'fulfilled';

\echo ' Q2b: status = pending (covering index) '
EXPLAIN (ANALYZE, BUFFERS)
SELECT reservation_id, member_id, reserved_on, expires_on, status
FROM   reservation
WHERE  title_id = :tid AND status = 'pending';

DROP INDEX idx_reservation_title_status_cov;
CREATE INDEX idx_reservation_title_status ON reservation (title_id, status);
VACUUM (ANALYZE) reservation;

\echo 'END: final index kept = idx_reservation_title_status (title_id, status)'
