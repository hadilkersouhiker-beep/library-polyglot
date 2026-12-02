# Justification: why MongoDB for the book catalogue

## 1. Access pattern

PostgreSQL handles the transactional side (members, copies, loans). The catalogue side is different:
it is read-heavy, and a book is always read **as a whole** (description, tags, topics with subtopics,
related books). Typical operations: open a book by ISBN, search by topic or tag, follow related books,
and count books per topic. Nothing here needs a multi-row transaction.

## 2. Why MongoDB fits

One book = one self-contained document. A single indexed read on `isbn` returns the whole page.
Arrays and nested arrays are stored natively and indexed (multikey indexes), and the aggregation
pipeline gives statistics without extra tables. We did not choose Neo4j because the only relationship
(related books) is simple and never needs deep traversal, and we did not choose Cassandra because
there is no heavy write stream: the catalogue is written once and read many times.

## 3. What PostgreSQL would lose / what we would lose by keeping it there

In 3NF the same data needs four more tables (`title_tag`, `topic`, `subtopic`, `related_title`),
and showing one book needs several joins. Adding a new descriptive field requires a migration.

## 4. The trade-off we accept

MongoDB has no foreign key to PostgreSQL. The link is the ISBN, so the two stores are kept consistent
by the seed scripts, not by the database. Title, author, loans and security stay in PostgreSQL (ACID, row-level security),
and are not duplicated in MongoDB.
