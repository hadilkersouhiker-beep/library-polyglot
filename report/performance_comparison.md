# Performance Comparison

All values come from `EXPLAIN (ANALYZE, BUFFERS)` outputs in `performance/results/`.

## Before and after

| Query | Index | Before (ms) | After (ms) | Speedup | Buffers before | Buffers after |
|---|---|---:|---:|---:|---:|---:|
| LOAN: latest 20 loans of a member | B-tree (member_id, borrowed_on DESC) | 102.266 | 0.422 | ~242x | 3753 | 23 |
| RESERVATION: fulfilled, by title | B-tree (title_id, status) | 1.946 | 0.353 | ~5.5x | 158 | 3 |
| RESERVATION: pending, by title | B-tree (title_id, status) | 0.240 | 0.029 | ~8x | 21 | 3 |
| TITLE array: editions formats | GIN (editions_formats) | 3.726 | 0.852 | ~4.4x | 159 | 156 |

## Plan changes

| Query | Before | After |
|---|---|---|
| LOAN | Parallel Seq Scan + top-N sort | Index Scan |
| RESERVATION fulfilled | Seq Scan | Bitmap Index Scan + Bitmap Heap Scan |
| RESERVATION pending | Index Scan on the partial unique index | Bitmap Index Scan + Bitmap Heap Scan |
| TITLE array | Seq Scan | Bitmap Index Scan + Bitmap Heap Scan |

## Meaning of the metrics
- **Execution Time:** the time PostgreSQL took to run the query, in milliseconds. Planning Time is reported separately.
- **Buffers:** the number of 8 kB pages accessed. `hit` means the page was already in PostgreSQL's cache; `read` means it had to be requested from outside that cache. Fewer buffers means less work.

## Analysis
- **LOAN** has the largest gain. The index finds the member's loans already sorted by date, so PostgreSQL stops after 20 rows instead of scanning the whole table and sorting.
- **RESERVATION** checked 19,999 rows to return one fulfilled reservation. With the index it reads only the matching entries. The pending query was already partly helped by the partial unique index, so its starting time was lower.
- **TITLE array** is much faster although buffers barely change. The query returns 2,000 of 10,000 titles, spread over 152 pages that must still be read. The gain mostly comes from no longer testing and rejecting the other 8,000 rows.

Times come from single runs and depend on the machine and cache.
