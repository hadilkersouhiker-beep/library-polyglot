const libraryDB = db.getSiblingDB("library_network");

// Query 1: Find books by topic

print("Query 1 : Search by topic 'Databases'");
const result1 = libraryDB.book_catalog.find({
    "topics.name": "Databases"
}).limit(5).toArray();

printjson(result1);