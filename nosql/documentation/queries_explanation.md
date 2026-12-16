# MongoDB Queries Explanation

# Query 1: Search Books by Topic

**Objective:**

Retrieve books that belong to a specific topic.

**MongoDB Query:**

javascript
print("Query 1 : Search by topic 'Databases'");
const result1 = col.find({
    "topics.name": "Databases"
}).limit(5).toArray();

printjson(result1);


**Explanation:**

The find() method retrieves documents matching the specified condition.

The query uses dot notation (topics.name) to search inside the embedded objects stored in the topics array.

It returns all books containing the topic "Databases".

**Result:**

![Query 1 Result](screenshots/query1Lyna.png)

## Q2: Find a book by ISBN
```javascript
db.book_catalog.findOne({ isbn: "ISBN-42" }, { _id: 0 })
```
Equality match on the unique index: only 1 document is examined instead of 10,000.

![Q1](screenshots/query1.png)

## Q3: Topic and subtopic (nested documents)
```javascript
db.book_catalog.find({ topics: { $elemMatch: { name: "Databases", subtopics: "MongoDB" } } })
```
`$elemMatch` forces both conditions on the same topic object. Result: 500 books.

![Q2](screenshots/query2.png)

## Q4: Books having all the given tags
```javascript
db.book_catalog.find({ tags: { $all: ["Python", "Programming"] } })
```
`$all` means both tags must be present (`$in` would accept either one).

![Q3](screenshots/query3.png)

## Q5: Aggregation, number of books per topic
```javascript
db.book_catalog.aggregate([
  { $unwind: "$topics" },
  { $group: { _id: "$topics.name", books: { $sum: 1 } } },
  { $sort: { books: -1, _id: 1 } },
  { $limit: 5 }
])
```
`$unwind` gives one document per topic, `$group` counts, `$sort` orders (with `_id` as a second key so the output is stable).

![Q4](screenshots/query4.png)

## Q6: Related books with their description ($lookup)
```javascript
db.book_catalog.aggregate([
  { $match: { isbn: "ISBN-1" } },
  { $lookup: { from: "book_catalog", localField: "relatedBooks", foreignField: "isbn", as: "related" } }
])
```
`relatedBooks` only holds ISBNs; `$lookup` (a self-join on the indexed `isbn`) turns them into real documents.

![Q5](screenshots/query5.png)

## Validation (bonus)
An invalid document is rejected: `db.book_catalog.insertOne({ isbn: "BAD" })` -> `Document failed validation`.

![Validation](screenshots/validation.png)