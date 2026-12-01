# MongoDB Queries Explanation

# Query 1: Search Books by Topic

**Objective:**

Retrieve books that belong to a specific topic.

**MongoDB Query:**

javascript
libraryDB.book_catalog.find({
    "topics.name": "Databases"
})


**Explanation:**

The find() method retrieves documents matching the specified condition.

The query uses dot notation (topics.name) to search inside the embedded objects stored in the topics array.

It returns all books containing the topic "Databases".

**Result:**

![Query 1 Result](screenshots/query1.png)