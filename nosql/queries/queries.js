// queries.js | MongoDB queries on library_network.book_catalog
// Run: mongosh -u student -p --authenticationDatabase admin --file /tmp/queries.js
const libraryDB = db.getSiblingDB("library_network");
const col = libraryDB.book_catalog;

function header(t) { print("\n==================================================\n" + t + "\n=================================================="); }

// ---------------------------------------------------------------
// Query 1: Search by ISBN (exact match, unique index)
// ---------------------------------------------------------------
header("Query 1 : Search by ISBN 'ISBN-42'");
printjson(col.findOne({ isbn: "ISBN-42" }, { _id: 0 }));

const plan1 = col.find({ isbn: "ISBN-42" }).explain("executionStats").executionStats;
print("Index used: " + (JSON.stringify(plan1).includes("IXSCAN") ? "YES (IXSCAN)" : "NO (COLLSCAN)") +
      " | docs examined: " + plan1.totalDocsExamined);

// ---------------------------------------------------------------
// Query 2: Keyword search (full-text index, ranked by relevance)
// ---------------------------------------------------------------
header("Query 2 : Keyword search 'machine learning'");
printjson(
  col.find(
    { $text: { $search: "machine learning" } },
    { _id: 0, isbn: 1, title: 1, tags: 1, score: { $meta: "textScore" } }
  ).sort({ score: { $meta: "textScore" } }).limit(5).toArray()
);

// ---------------------------------------------------------------
// Query 3: Search by topic AND subtopic (nested documents in an array)
// $elemMatch forces both conditions to hold on the SAME topic object
// ---------------------------------------------------------------
header("Query 3 : Topic 'Databases' with subtopic 'MongoDB'");
printjson(
  col.find(
    { topics: { $elemMatch: { name: "Databases", subtopics: "MongoDB" } } },
    { _id: 0, isbn: 1, title: 1, "topics.name": 1, "topics.subtopics": 1 }
  ).limit(5).toArray()
);
print("Total matching books: " +
  col.countDocuments({ topics: { $elemMatch: { name: "Databases", subtopics: "MongoDB" } } }));

// ---------------------------------------------------------------
// Query 4: Filter by language (combined with a topic)
// ---------------------------------------------------------------
header("Query 4 : Arabic books about 'Algorithms'");
printjson(
  col.find(
    { language: "ar", "topics.name": "Algorithms" },
    { _id: 0, isbn: 1, title: 1, language: 1, "description.short": 1 }
  ).sort({ publishedYear: -1 }).limit(5).toArray()
);
print("Total: " + col.countDocuments({ language: "ar", "topics.name": "Algorithms" }));

// ---------------------------------------------------------------
// Query 5: Array operators
//   5a) $all  : books whose tags contain ALL the given keywords
//   5b) reverse relationship: which books list ISBN-1 in relatedBooks?
// ---------------------------------------------------------------
header("Query 5a : tags contain both 'Python' and 'Programming' ($all)");
printjson(
  col.find({ tags: { $all: ["Python", "Programming"] } },
           { _id: 0, isbn: 1, title: 1, tags: 1 }).limit(3).toArray()
);

header("Query 5b : books that reference 'ISBN-1' as a related book");
printjson(col.find({ relatedBooks: "ISBN-1" }, { _id: 0, isbn: 1, title: 1, relatedBooks: 1 }).toArray());

// ---------------------------------------------------------------
// Query 6 (AGGREGATION): number of books per topic and language
// $unwind (array -> one doc per topic) -> $group -> $sort
// ---------------------------------------------------------------
header("Query 6 : Aggregation - books per topic and language");
printjson(
  col.aggregate([
    { $unwind: "$topics" },
    { $group: {
        _id: { topic: "$topics.name", language: "$language" },
        books: { $sum: 1 },
        avgYear: { $avg: "$publishedYear" }
    } },
    { $sort: { "_id.topic": 1, "_id.language": 1 } },
    { $limit: 12 }
  ]).toArray()
);

header("Query 6b : Aggregation - books per publication decade ($bucket)");
printjson(
  col.aggregate([
    { $bucket: {
        groupBy: "$publishedYear",
        boundaries: [1990, 2000, 2010, 2020, 2030],
        output: { books: { $sum: 1 }, languages: { $addToSet: "$language" } }
    } }
  ]).toArray()
);

// ---------------------------------------------------------------
// Query 7 (AGGREGATION + $lookup): resolve relatedBooks ISBNs into titles
// (a self-join inside MongoDB, executed on the isbn index)
// ---------------------------------------------------------------
header("Query 7 : Related books of 'ISBN-1' with their titles ($lookup)");
printjson(
  col.aggregate([
    { $match: { isbn: "ISBN-1" } },
    { $lookup: { from: "book_catalog", localField: "relatedBooks", foreignField: "isbn", as: "related" } },
    { $project: { _id: 0, isbn: 1, title: 1, "related.isbn": 1, "related.title": 1, "related.language": 1 } }
  ]).toArray()
);
