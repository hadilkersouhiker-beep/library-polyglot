# Index Trade-offs

## Why an index can speed up a search
Without a suitable index, PostgreSQL may read the whole table and test every row. An index is a separate structure that points directly to the matching rows.

- **B-tree:** keeps keys sorted. Good for equality, ranges and ordering.
- **GIN:** indexes each element inside a value. Good for array containment (`@>`).

An index is not always used. If a query returns a large part of the table, or the table is small, a Seq Scan can be cheaper.

## Cost: storage

| Index | Size | Compared with its table |
|---|---:|---:|
| B-tree (title_id, status) | 568 kB | 44.94% |
| Covering version with INCLUDE (tested, not kept) | 1160 kB | about 92% |
| GIN (editions_formats) | 72 kB | 5.92% |

The size of the LOAN index was not measured.

## Cost: writes
- **INSERT:** each new row must also be added to the indexes.
- **UPDATE:** changing an indexed column requires new index entries, and other updates can require them too.
- **DELETE:** old index entries remain until VACUUM cleans them up.

Measured on a copy of RESERVATION: inserting 19,999 rows took 63.437 ms without the new index and 119.240 ms with it, about 1.9 times longer (single run). UPDATE and DELETE costs were not measured.

## Decisions

| Index | Decision | Reason |
|---|---|---|
| (member_id, borrowed_on DESC) | Keep | Very large gain on a frequent search |
| (title_id, status) | Keep | Good gain for a moderate size |
| Covering index on RESERVATION | Not kept | Faster (0.161 and 0.025 ms) but twice the size |
| GIN on editions_formats | Keep | Small and useful for `@>` searches |

## Conclusion
Create indexes for searches that are frequent and selective. Avoid indexing every column, because each index costs disk space and write time.
