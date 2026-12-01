// Query 1: Find books by topic

// version 1: Find all books with the topic "Databases"
db.book_catalog.find({
    "topics.name": "Databases"
})

// version 2: find 5 books with the topic "Databases"
db.book_catalog.find({
    "topics.name": "Databases"
}).limit(5);