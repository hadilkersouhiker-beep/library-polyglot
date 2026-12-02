// queries.js | 5 requetes MongoDB sur library_network.book_catalog
// Lancer: mongosh -u student -p --authenticationDatabase admin --file /tmp/queries.js
const col = db.getSiblingDB("library_network").book_catalog;
function header(t) { print("\n=========== " + t + " ==========="); }

// Q1: chercher un livre par ISBN (find simple)
header("Q1: livre ISBN-42");
printjson(col.findOne({ isbn: "ISBN-42" }, { _id: 0 }));
const plan = col.find({ isbn: "ISBN-42" }).explain("executionStats").executionStats;
print("Documents examines: " + plan.totalDocsExamined + " (index utilise)");

// Q2: topic ET subtopic dans le meme objet ($elemMatch)
header("Q2: topic 'Databases' avec subtopic 'MongoDB'");
const q2 = { topics: { $elemMatch: { name: "Databases", subtopics: "MongoDB" } } };
printjson(col.find(q2, { _id: 0, isbn: 1, topics: 1 }).limit(3).toArray());
print("Total: " + col.countDocuments(q2));

// Q3: livres qui ont TOUS ces tags ($all)
header("Q3: tags 'Python' ET 'Programming'");
printjson(col.find({ tags: { $all: ["Python", "Programming"] } },
                   { _id: 0, isbn: 1, tags: 1 }).limit(3).toArray());

// Q4: AGGREGATION: nombre de livres par topic
header("Q4: aggregation - livres par topic");
printjson(col.aggregate([
  { $unwind: "$topics" },
  { $group: { _id: "$topics.name", books: { $sum: 1 } } },
  { $sort: { books: -1, _id: 1 } },
  { $limit: 5 }
]).toArray());

// Q5: livres lies, avec leur description ($lookup)
header("Q5: livres lies de ISBN-1");
printjson(col.aggregate([
  { $match: { isbn: "ISBN-1" } },
  { $lookup: { from: "book_catalog", localField: "relatedBooks",
               foreignField: "isbn", as: "related" } },
  { $project: { _id: 0, isbn: 1, "related.isbn": 1, "related.description.short": 1 } }
]).toArray());
