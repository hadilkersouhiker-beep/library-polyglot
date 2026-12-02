const col = db.getSiblingDB("library_network").book_catalog;
function header(t) { print("\n=========== " + t + " ==========="); }


// Query 1: Find books by topic

print("Query 1 : Search by topic 'Databases'");
const result1 = col.find({
    "topics.name": "Databases"
}).limit(5).toArray();

printjson(result1);

// Q2: Find books by ISBN

header("Q2: Book ISBN-42");
printjson(col.findOne({ isbn: "ISBN-42" }, { _id: 0 }));
const plan = col.find({ isbn: "ISBN-42" }).explain("executionStats").executionStats;
print("Documents examined: " + plan.totalDocsExamined + " (index utilized)");

// Q3: topic and subtopic in the same object ($elemMatch)
header("Q3: topic 'Databases' with subtopic 'MongoDB'");
const q3 = { topics: { $elemMatch: { name: "Databases", subtopics: "MongoDB" } } };
printjson(col.find(q3, { _id: 0, isbn: 1, topics: 1 }).limit(3).toArray());
print("Total: " + col.countDocuments(q3));

// Q4: books that have ALL these tags ($all)
header("Q4: tags 'Python' and 'Programming'");
printjson(col.find({ tags: { $all: ["Python", "Programming"] } },
                   { _id: 0, isbn: 1, tags: 1 }).limit(3).toArray());

// Q5: AGGREGATION: nbr of books per topic
header("Q5: aggregation - nbr of books per topic");
printjson(col.aggregate([
  { $unwind: "$topics" },
  { $group: { _id: "$topics.name", books: { $sum: 1 } } },
  { $sort: { books: -1, _id: 1 } },
  { $limit: 5 }
]).toArray());

// Q6: books related by ISBN, with their description ($lookup)
header("Q6: books related to ISBN-1");
printjson(col.aggregate([
  { $match: { isbn: "ISBN-1" } },
  { $lookup: { from: "book_catalog", localField: "relatedBooks",
               foreignField: "isbn", as: "related" } },
  { $project: { _id: 0, isbn: 1, "related.isbn": 1, "related.description.short": 1 } }
]).toArray());