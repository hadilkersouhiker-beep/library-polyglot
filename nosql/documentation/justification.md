# MongoDB Justification — Book Catalog

# 1. Access Pattern

In our Library Management System, MongoDB is used to manage the detailed information of books through a dedicated "book_catalog" collection.

The main access pattern consists of retrieving a book's descriptive information, searching for books using tags and topics, exploring related books, and analyzing the distribution of books across topics.

These operations often require accessing several related pieces of descriptive information together.

# 2. Why MongoDB?

MongoDB was selected because its document-oriented model is suitable for storing semi-structured and nested data.

Each book is represented by a single document containing:

- A nested description with short and detailed summaries.
- An array of tags for keyword-based searches.
- An array of topics with their corresponding subtopics.
- An array of related book ISBNs.

This structure allows us to retrieve the different details of a book from one document without requiring multiple joins.

MongoDB also provides flexible querying and aggregation capabilities.

# 3. What Would We Lose by Keeping This Data in PostgreSQL?

Keeping all catalog details in PostgreSQL would be possible, but it could require additional tables and relationships to represent nested topics, subtopics, tags, and related books.

Retrieving the complete catalog information could involve several joins, making the document-oriented approach more convenient for this particular access pattern.

By using MongoDB, we benefit from a flexible document structure and the ability to retrieve related descriptive information together.

# Conclusion

MongoDB complements PostgreSQL in our project. PostgreSQL manages the structured library operations, while MongoDB manages the detailed and nested book catalog information. This combination allows each database system to handle the part of the application that best matches its data model.