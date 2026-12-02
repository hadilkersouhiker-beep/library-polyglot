# MongoDB Queries Explanation

Database: `library_network` — Collection: `book_catalog` (10,000 documents).
All queries are in `queries/queries.js`. Run them with:

```bash
docker cp .\nosql\queries\queries.js advdb-mongo:/tmp/queries.js
docker exec -it advdb-mongo mongosh -u student -p --authenticationDatabase admin --file /tmp/queries.js
```

---

## Query 1 — Search by ISBN

**Objective:** retrieve the full catalog record of one book from its ISBN (the key shared with PostgreSQL `title.isbn`).

```javascript
db.book_catalog.findOne({ isbn: "ISBN-42" }, { _id: 0 })
```

**Explanation:** an equality match on `isbn`. Because of the **unique index** on `isbn`, MongoDB uses an `IXSCAN` and examines only 1 document instead of scanning all 10,000 (we print the `explain("executionStats")` to prove it). One read returns description, tags, topics and related books together — no join.

![Query 1](screenshots/query1.png)

## Query 2 — Keyword search (full-text)

**Objective:** find books by a free keyword, ranked by relevance.

```javascript
db.book_catalog.find(
  { $text: { $search: "machine learning" } },
  { score: { $meta: "textScore" } }
).sort({ score: { $meta: "textScore" } }).limit(5)
```

**Explanation:** `$text` uses the **text index** (`text_search`) built on `title`, `description.short`, `description.summary` and `tags`. Words are stemmed and matched in any order; `textScore` gives a relevance score used to sort the results.

![Query 2](screenshots/query2.png)

## Query 3 — Search by topic and subtopic (nested documents)

**Objective:** books that cover the topic "Databases" **and** the subtopic "MongoDB".

```javascript
db.book_catalog.find({ topics: { $elemMatch: { name: "Databases", subtopics: "MongoDB" } } })
```

**Explanation:** `topics` is an array of nested objects, each with its own `subtopics` array. `$elemMatch` requires both conditions to be true on the **same** topic object (plain dot notation could match them on different elements). Result: 500 books.

![Query 3](screenshots/query3.png)

## Query 4 — Filter by language

**Objective:** Arabic books about "Algorithms", newest first.

```javascript
db.book_catalog.find({ language: "ar", "topics.name": "Algorithms" }).sort({ publishedYear: -1 })
```

**Explanation:** combines a top-level field (`language`, indexed) with a path inside the nested array (`topics.name`, multikey index). A projection keeps only the useful fields. Result: 167 books.

![Query 4](screenshots/query4.png)

## Query 5 — Array operators

**5a — `$all`:** books whose `tags` array contains *all* the given keywords.

```javascript
db.book_catalog.find({ tags: { $all: ["Python", "Programming"] } })
```

**5b — reverse relationship:** which books list `ISBN-1` in their `relatedBooks`?

```javascript
db.book_catalog.find({ relatedBooks: "ISBN-1" })
```

**Explanation:** querying an array field with a plain value matches if any element equals it (served by the multikey index on `relatedBooks`). This is the "who points to this book?" question, answered without a join table.

![Query 5](screenshots/query5.png)

## Query 6 — Aggregation: statistics per topic, language and decade

**6a — books per topic and language**

```javascript
db.book_catalog.aggregate([
  { $unwind: "$topics" },
  { $group: { _id: { topic: "$topics.name", language: "$language" },
              books: { $sum: 1 }, avgYear: { $avg: "$publishedYear" } } },
  { $sort: { "_id.topic": 1, "_id.language": 1 } }
])
```

`$unwind` turns each element of `topics` into its own document, `$group` counts books and averages the publication year for each (topic, language) pair, `$sort` orders the output.

**6b — books per decade (`$bucket`)**

```javascript
db.book_catalog.aggregate([
  { $bucket: { groupBy: "$publishedYear", boundaries: [1990, 2000, 2010, 2020, 2030],
               output: { books: { $sum: 1 }, languages: { $addToSet: "$language" } } } }
])
```

`$bucket` groups documents into year ranges and collects the distinct languages in each range.

![Query 6a](screenshots/query6p1.png)

![Query 6b](screenshots/query6p2.png)

## Query 7 — Aggregation with `$lookup`: resolve related books

**Objective:** show the related books of `ISBN-1` with their titles instead of bare ISBNs.

```javascript
db.book_catalog.aggregate([
  { $match: { isbn: "ISBN-1" } },
  { $lookup: { from: "book_catalog", localField: "relatedBooks", foreignField: "isbn", as: "related" } },
  { $project: { _id: 0, isbn: 1, title: 1, "related.isbn": 1, "related.title": 1 } }
])
```

**Explanation:** `$match` uses the ISBN index first, then `$lookup` performs a self-join of `relatedBooks` against `isbn`. This is the one place where we simulate a join; it stays cheap because it is done on only the matched documents and the indexed `isbn` field.

![Query 7](screenshots/query7.png)
