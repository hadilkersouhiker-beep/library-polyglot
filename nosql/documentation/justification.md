# MongoDB Justification — Book Catalog

## 1. Access pattern

PostgreSQL handles the transactional side of the library (members, copies, loans). The **catalog side** has a different workload: it is read-heavy and always read **one book at a time as a whole**: description, tags, topics with subtopics, language and related books. Typical operations are: open a book page by ISBN, search by keyword / tag / topic / language, follow "related books", and compute statistics per topic. Nothing here needs multi-row transactions; the descriptive data is written once and read many times.

## 2. Why MongoDB fits

Each book is one self-contained document: a nested `description`, an array of `tags`, an array of `topics` where every topic holds its own `subtopics` array, and an array of `relatedBooks`. The whole page of a book is returned by **one indexed read** (`isbn`), and the shape can differ from one book to another without any schema change (a new field such as `reviews` or `translations` can be added to some documents only). MongoDB also gives us what the access pattern needs natively: multikey indexes on arrays, a text index for keywords, `$elemMatch` for nested objects, and an aggregation pipeline (`$unwind`, `$group`, `$bucket`, `$lookup`) for statistics.

## 3. What we would lose by keeping it in PostgreSQL

In 3NF the same data needs four extra tables (`title_tag`, `topic`, `subtopic`, `related_title`) plus junction keys. Showing one book page would take several joins, and "books about topic X with subtopic Y" would be a join across three tables. We could keep tags in a `TEXT[]` column with GIN (as the relational `title` table does), but the nested topic → subtopic hierarchy and the free-form descriptive fields would still be awkward, and every new descriptive attribute would require a migration. Keyword relevance ranking would also need a separate `tsvector` setup.

**Trade-off we accept:** MongoDB does not enforce a foreign key to PostgreSQL. The link is the ISBN, so consistency between the two stores (an ISBN existing in both) is kept by the seed scripts, not by the database. Loans, stock and security stay in PostgreSQL, where ACID guarantees and row-level security matter.

## Conclusion

PostgreSQL stays the system of record for operations; MongoDB serves the catalog, where one-document reads, nested arrays and flexible schema give the best fit.
