# MongoDB Document Structure – Book Catalog
# 1. Overview

The NoSQL part of the Library Management System uses MongoDB to store additional information about books.

The database is named library_network, and the collection is named book_catalog.

PostgreSQL keeps the identity of a book (title, authors, copies, loans). MongoDB keeps
only the **descriptive catalogue data** that does not fit tables well.

Each document represents one book. The MongoDB collection is linked to the PostgreSQL title table through the "ISBN" field.

# 2. Document Model

The collection uses an embedded document structure.

Each book document contains the following fields:

Field	Type	Description
isbn	String	Unique identifier of the book, used to link it with PostgreSQL
description	Object	Contains short and detailed descriptions
description.short	String	Short description of the book
description.summary	String	Detailed summary of the book
tags	Array of Strings	Keywords describing the book's content
topics	Array of Objects	Main topics covered by the book
topics.name	String	Name of a main topic
topics.subtopics	Array of Strings	Subtopics related to the main topic
relatedBooks	Array of Strings	ISBNs of related books
# 3. Example Document
json
{
  "isbn": "ISBN-1",
  "description": {
    "short": "An introduction to databases.",
    "summary": "This book explores Databases and introduces topics such as SQL, MongoDB, Data Modeling."
  },
  "tags": [
     "Database",
    "SQL",
    "MongoDB",
    "Data Modeling"
  ],
  "topics": [
    {
      "name": "Databases",
      "subtopics": [
        "SQL",
        "MongoDB",
        "Data Modeling"
      ]
    }
  ],
  "relatedBooks": []
}

# 4. Design Decisions
Embedded Documents

The description field is embedded inside the book document because it contains information directly related to the book.

Arrays

Arrays are used for tags, topics, and relatedBooks because a book can have multiple keywords, topics, and related books.

Nested Structure

The topics field contains objects with a main topic and its corresponding subtopics. This structure organizes information hierarchically.

ISBN as a Reference

The ISBN is used as a common identifier between MongoDB and PostgreSQL. This allows the two databases to refer to the same book without duplicating the entire relational structure.

# 5. Indexing

A unique ascending index is created on the isbn field:

javascript
db.book_catalog.createIndex(
  { isbn: 1 },
  { unique: true }
);


This ensures that each book has a unique ISBN and improves searches by ISBN.

## 6. Validation

The collection has a `$jsonSchema` validator (the MongoDB equivalent of CHECK constraints):
`isbn` must match `ISBN-<number>`, and `description`, `tags`, `topics`, `relatedBooks` are required.
A document without them is rejected with `Document failed validation`.

# 7. Data Volume

The collection contains 10,000 generated book documents:

5,000 books related to Informatics.
5,000 books related to general library categories.
20 categories in total.

The dataset is generated using the seed.js script.

# 8. Conclusion

The document structure provides a flexible way to store book descriptions, tags (keywords), topics, subtopics, and relationships between books.

MongoDB complements PostgreSQL by managing additional catalogue information using a document-oriented model.
