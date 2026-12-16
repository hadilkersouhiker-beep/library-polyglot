# Query 1: Loan Performance Optimization

## OBJECTIVE

Retrieve the 20 most recent loans of a specific member.
.موظف المكتبة يحب يشوف آخر 20 إعارة تاع عضو معيّن

## PERFORMANCE COMPARISON

| Metric | Before Tuning | After Tuning |
|---|---:|---:|
| Scan Type | Parallel Seq Scan | Index Scan |
| Execution Time | 102.266 ms | 0.422 ms |
| Shared Buffers | 3753 | 23 |
| Sorting | Top-N Heapsort | No separate Sort |
| Index Used | No | Yes |

## OPTIMIZATION

A composite B-tree index was created to improve the performance of the loan retrieval query.

**Index Name:** `idx_loan_member_borrowed`

**Indexed Columns:** `(member_id, borrowed_on DESC)`

This index allows PostgreSQL to quickly find loans belonging to a specific member while retrieving the most recent loans first, without requiring a separate sorting operation.

## PERFORMANCE RESULTS

The execution time decreased from 102.266 ms to 0.422 ms.

- **Speedup:** Approximately 242 times faster.
- **Execution Time Reduction:** 99.59%.

## CONCLUSION

The composite B-tree index significantly improved the performance of the loan retrieval query.

PostgreSQL changed its execution plan from a Parallel Sequential Scan to an Index Scan, reducing the execution time and avoiding a separate sorting operation.

## TRADE-OFF

Although the index improves query performance, it requires additional storage space and introduces overhead during INSERT, UPDATE, and DELETE operations.