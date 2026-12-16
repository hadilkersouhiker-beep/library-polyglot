\timing on
CREATE EXTENSION IF NOT EXISTS citus;

-- 1) Register the workers
SELECT * FROM citus_add_node('citus_worker1', 5432);
SELECT * FROM citus_add_node('citus_worker2', 5432);
SELECT * FROM citus_get_active_worker_nodes();

-- 2) Single-node table (baseline), 500 000 loans, 1000 members
DROP TABLE IF EXISTS loan_single, loan_dist;
CREATE TABLE loan_single (
  loan_id     BIGINT NOT NULL,
  member_id   INT    NOT NULL,
  copy_id     INT    NOT NULL,
  borrowed_on DATE   NOT NULL,
  due_on      DATE   NOT NULL,
  returned_on DATE,
  PRIMARY KEY (member_id, loan_id)
);
INSERT INTO loan_single
SELECT g,
       1 + (random()*999)::int,
       1 + (random()*4999)::int,
       d, d + 14, d + (random()*20)::int
FROM generate_series(1,500000) g,
     LATERAL (SELECT DATE '2024-01-01' + (random()*600)::int AS d) x;
CREATE INDEX ON loan_single (borrowed_on);
ANALYZE loan_single;

-- 3) Distributed table: same structure, same rows, distributed by member_id
CREATE TABLE loan_dist (LIKE loan_single INCLUDING ALL);
SELECT create_distributed_table('loan_dist', 'member_id');
INSERT INTO loan_dist SELECT * FROM loan_single;
ANALYZE loan_dist;

SELECT nodename, count(*) AS shards
FROM citus_shards WHERE table_name = 'loan_dist'::regclass
GROUP BY nodename;

-- 4) Compare the same queries on both tables
\echo ' Q-A : loans of ONE member (router query, hits a single shard) '
EXPLAIN (ANALYZE) SELECT * FROM loan_single WHERE member_id = 42;
EXPLAIN (ANALYZE) SELECT * FROM loan_dist   WHERE member_id = 42;

\echo ' Q-B : top 10 members by number of loans (parallel on all shards) '
EXPLAIN (ANALYZE) SELECT member_id, count(*) c FROM loan_single GROUP BY member_id ORDER BY c DESC LIMIT 10;
EXPLAIN (ANALYZE) SELECT member_id, count(*) c FROM loan_dist   GROUP BY member_id ORDER BY c DESC LIMIT 10;

\echo ' Q-C : loans per month (aggregation without the distribution key) '
EXPLAIN (ANALYZE) SELECT date_trunc('month', borrowed_on) m, count(*) FROM loan_single GROUP BY 1 ORDER BY 1;
EXPLAIN (ANALYZE) SELECT date_trunc('month', borrowed_on) m, count(*) FROM loan_dist   GROUP BY 1 ORDER BY 1;
