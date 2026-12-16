\echo '====COMPONENT C: PERFORMANCE AND TUNING STUDY===='
\echo '====QUERY 1: LOAN===='

\echo '====STEP 1: BEFORE TUNING (Without Composite B-tree Index)===='

EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM loan
WHERE member_id = 13
ORDER BY borrowed_on DESC
LIMIT 20;

\echo '====STEP 2: CREATE COMPOSITE B-TREE INDEX===='

CREATE INDEX IF NOT EXISTS idx_loan_member_borrowed
ON loan (member_id, borrowed_on DESC);

\echo '====STEP 3: UPDATE TABLE STATISTICS===='

ANALYZE loan;

\echo '====STEP 4: AFTER TUNING (Using Composite B-tree Index)===='

EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM loan
WHERE member_id = 13
ORDER BY borrowed_on DESC
LIMIT 20;
