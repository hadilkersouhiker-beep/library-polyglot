// seed.js | MongoDB catalogue: library_network.book_catalog
// Run: mongosh -u student -p --authenticationDatabase admin --file /tmp/seed.js
// Design: title / author / language live in PostgreSQL (single source of truth).
// MongoDB keeps only what does not fit tables well: description, tags,
// nested topics -> subtopics, relatedBooks. The link is the ISBN.
const libraryDB = db.getSiblingDB("library_network");

const categories = [
  // Informatics (10)
  { name: "Databases",              subtopics: ["SQL", "MongoDB", "Data Modeling"] },
  { name: "Programming",            subtopics: ["Python", "Java", "C++"] },
  { name: "Artificial Intelligence",subtopics: ["Machine Learning", "Neural Networks"] },
  { name: "Computer Networks",      subtopics: ["Network Protocols", "Internet"] },
  { name: "Software Engineering",   subtopics: ["Design Patterns", "Software Testing"] },
  { name: "Cybersecurity",          subtopics: ["Data Protection", "Network Security"] },
  { name: "Web Development",        subtopics: ["HTML", "CSS", "JavaScript"] },
  { name: "Operating Systems",      subtopics: ["Linux", "Process Management"] },
  { name: "Data Science",           subtopics: ["Data Analysis", "Statistics"] },
  { name: "Algorithms",             subtopics: ["Sorting", "Searching"] },
  // General library (10)
  { name: "Literature",             subtopics: ["Novels", "Short Stories"] },
  { name: "History",                subtopics: ["World History", "Ancient History"] },
  { name: "Science",                subtopics: ["Physics", "Chemistry", "Biology"] },
  { name: "Philosophy",             subtopics: ["Ethics", "Logic"] },
  { name: "Education",              subtopics: ["Learning", "Teaching"] },
  { name: "Poetry",                 subtopics: ["Classical Poetry", "Modern Poetry"] },
  { name: "Geography",              subtopics: ["Countries", "Environment"] },
  { name: "Psychology",             subtopics: ["Human Behavior", "Cognition"] },
  { name: "Children's Books",       subtopics: ["Stories", "Fairy Tales"] },
  { name: "Arts",                   subtopics: ["Painting", "Music"] }
];

const N = 10000;

// ---- Schema validation (MongoDB's counterpart of constraints) ----
const validator = { $jsonSchema: {
  bsonType: "object",
  required: ["isbn", "description", "tags", "topics", "relatedBooks"],
  properties: {
    isbn: { bsonType: "string", pattern: "^ISBN-[0-9]+$" },
    description: { bsonType: "object", required: ["short", "summary"] },
    tags: { bsonType: "array", minItems: 1, items: { bsonType: "string" } },
    topics: { bsonType: "array", minItems: 1,
      items: { bsonType: "object", required: ["name", "subtopics"],
               properties: { subtopics: { bsonType: "array" } } } },
    relatedBooks: { bsonType: "array" }
  } } };

if (libraryDB.getCollectionNames().includes("book_catalog")) {
  libraryDB.runCommand({ collMod: "book_catalog", validator: validator });
} else {
  libraryDB.createCollection("book_catalog", { validator: validator });
}

// ---- Documents ----
const operations = [];
for (let i = 1; i <= N; i++) {
  // first 5000 = informatics, last 5000 = general library
  const categoryIndex = i <= 5000 ? (i - 1) % 10 : 10 + ((i - 5001) % 10);
  const c = categories[categoryIndex];
  const book = {
    isbn: "ISBN-" + i,
    description: {
      short: "An introduction to " + c.name + ".",
      summary: "This book explores " + c.name +
               " and introduces topics such as " + c.subtopics.join(", ") + "."
    },
    tags: [c.name, ...c.subtopics],           // same tags as PostgreSQL title.tags
    topics: [{ name: c.name, subtopics: c.subtopics }],
    relatedBooks: [
      "ISBN-" + (i === N ? 1 : i + 1),
      "ISBN-" + (i > N - 2 ? i - (N - 2) : i + 2)
    ]
  };
  operations.push({ replaceOne: { filter: { isbn: book.isbn }, replacement: book, upsert: true } });
}
const result = libraryDB.book_catalog.bulkWrite(operations);

// ---- Indexes (rebuilt every run so the script is re-runnable) ----
libraryDB.book_catalog.dropIndexes();
libraryDB.book_catalog.createIndex({ isbn: 1 }, { unique: true });            // lookup + link to PostgreSQL
libraryDB.book_catalog.createIndex({ tags: 1 });                              // multikey
libraryDB.book_catalog.createIndex({ "topics.name": 1 });                     // multikey on nested array
libraryDB.book_catalog.createIndex({ relatedBooks: 1 });                      // reverse lookup
libraryDB.book_catalog.createIndex(
  { "description.short": "text", "description.summary": "text", tags: "text" },
  { name: "text_search" });                                                   // $text keyword search

print("New documents: " + result.upsertedCount);
print("Total documents: " + libraryDB.book_catalog.countDocuments());
