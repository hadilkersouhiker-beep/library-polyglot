const libraryDB = db.getSiblingDB("library_network");

const categories = [
    // Informatics (10)
    {
        name: "Databases",
        subtopics: ["SQL", "MongoDB", "Data Modeling"]
    },
    {
        name: "Programming",
        subtopics: ["Python", "Java", "C++"]
    },
    {
        name: "Artificial Intelligence",
        subtopics: ["Machine Learning", "Neural Networks"]
    },
    {
        name: "Computer Networks",
        subtopics: ["Network Protocols", "Internet"]
    },
    {
        name: "Software Engineering",
        subtopics: ["Design Patterns", "Software Testing"]
    },
    {
        name: "Cybersecurity",
        subtopics: ["Data Protection", "Network Security"]
    },
    {
        name: "Web Development",
        subtopics: ["HTML", "CSS", "JavaScript"]
    },
    {
        name: "Operating Systems",
        subtopics: ["Linux", "Process Management"]
    },
    {
        name: "Data Science",
        subtopics: ["Data Analysis", "Statistics"]
    },
    {
        name: "Algorithms",
        subtopics: ["Sorting", "Searching"]
    },

    // General Library (10)
    {
        name: "Literature",
        subtopics: ["Novels", "Short Stories"]
    },
    {
        name: "History",
        subtopics: ["World History", "Ancient History"]
    },
    {
        name: "Science",
        subtopics: ["Physics", "Chemistry", "Biology"]
    },
    {
        name: "Philosophy",
        subtopics: ["Ethics", "Logic"]
    },
    {
        name: "Education",
        subtopics: ["Learning", "Teaching"]
    },
    {
        name: "Poetry",
        subtopics: ["Classical Poetry", "Modern Poetry"]
    },
    {
        name: "Geography",
        subtopics: ["Countries", "Environment"]
    },
    {
        name: "Psychology",
        subtopics: ["Human Behavior", "Cognition"]
    },
    {
        name: "Children's Books",
        subtopics: ["Stories", "Fairy Tales"]
    },
    {
        name: "Arts",
        subtopics: ["Painting", "Music"]
    }
];

const N = 10000;

// Schema Validation

const validator = {
    $jsonSchema: {
        bsonType: "object",
        required: [
            "isbn",
            "description",
            "tags",
            "topics",
            "relatedBooks"
        ],
        properties: {
            isbn: {
                bsonType: "string",
                pattern: "^ISBN-[0-9]+$"
            },
            description: {
                bsonType: "object",
                required: ["short", "summary"],
                properties: {
                    short: { bsonType: "string" },
                    summary: { bsonType: "string" }
                }
            },
            tags: {
                bsonType: "array",
                minItems: 1,
                items: { bsonType: "string" }
            },
            topics: {
                bsonType: "array",
                minItems: 1,
                items: {
                    bsonType: "object",
                    required: ["name", "subtopics"],
                    properties: {
                        name: { bsonType: "string" },
                        subtopics: {
                            bsonType: "array",
                            items: { bsonType: "string" }
                        }
                    }
                }
            },
            relatedBooks: {
                bsonType: "array",
                items: { bsonType: "string" }
            }
        }
    }
};

// Create collection or update its validator
if (libraryDB.getCollectionNames().includes("book_catalog")) {
    libraryDB.runCommand({
        collMod: "book_catalog",
        validator: validator,
        validationLevel: "strict"
    });
} else {
    libraryDB.createCollection("book_catalog", {
        validator: validator
    });
}

const operations = [];

for (let i = 1; i <= N; i++) {

    // First 5000 Informatics
    // Last 5000 General Library

    const categoryIndex = i <= 5000
        ? (i - 1) % 10
        : 10 + ((i - 5001) % 10);

    const category = categories[categoryIndex];

    // Same tags will be stored in PostgreSQL
    const tags = [
        category.name,
        ...category.subtopics
    ];

    const book = {
        isbn: "ISBN-" + i,

        description: {
            short: "An introduction to " + category.name + ".",
            summary: "This book explores " +
                category.name + " and introduces topics such as " +
                category.subtopics.join(", ") + "."
        },

        tags: tags,

        topics: [
            {
                name: category.name,
                subtopics: category.subtopics
            }
        ],

        relatedBooks: [
            "ISBN-" + (i === N ? 1 : i + 1),
            "ISBN-" + (i > N - 2 ? i - (N - 2) : i + 2)
        ]
    };

    operations.push({
        replaceOne: {
            filter: { isbn: book.isbn },
            replacement: book,
            upsert: true
        }
    });
}


const result = libraryDB.book_catalog.bulkWrite(operations);

// Unique ISBN
libraryDB.book_catalog.createIndex(
    { isbn: 1 },
    { unique: true }
);

// Index for searching by tags
libraryDB.book_catalog.createIndex({ tags: 1 });

// Index for searching by topic name
libraryDB.book_catalog.createIndex({ "topics.name": 1 });

// Text search in descriptions and tags
libraryDB.book_catalog.createIndex(
    {
        "description.short": "text",
        "description.summary": "text",
        tags: "text"
    },
    { name: "text_search" }
);

print("New documents: " + result.upsertedCount);
print("Total documents: " +
    libraryDB.book_catalog.countDocuments());
