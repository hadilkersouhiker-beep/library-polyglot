const libraryDB = db.getSiblingDB("library_network");

const categories = [
    // Informatique 10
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

    // Bibliothèque générale 20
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

const languages = ["en", "fr", "ar"];

const operations = [];

for (let i = 1; i <= 10000; i++) {

    // First 5000 Informatique
    // Last 5000 Bibliothèque générale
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
        title: "Book " + i,                          // same name as PostgreSQL title.name
        language: languages[i % languages.length],   // en / fr / ar
        authors: ["Author " + (i % 500 + 1)],
        publishedYear: 1990 + (i % 35),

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
            "ISBN-" + (i === 10000 ? 1 : i + 1),
            "ISBN-" + (i > 9998 ? i - 9998 : i + 2)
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

// ---- Indexes ----
// 1) unique index on isbn  -> lookup by ISBN + link with PostgreSQL
libraryDB.book_catalog.createIndex({ isbn: 1 }, { unique: true });
// 2) multikey indexes on arrays / nested arrays -> tag, topic and language searches
libraryDB.book_catalog.createIndex({ tags: 1 });
libraryDB.book_catalog.createIndex({ "topics.name": 1 });
libraryDB.book_catalog.createIndex({ language: 1 });
// 3) text index -> keyword search ($text)
libraryDB.book_catalog.createIndex(
    { title: "text", "description.short": "text", "description.summary": "text", tags: "text" },
    {
        name: "text_search",
        default_language: "english",
        // IMPORTANT: by default MongoDB reads a field called "language" as the
        // text-index language of the document ("ar" is not supported -> error).
        // We point the override to a field that does not exist.
        language_override: "textLang"
    }
);
// 4) index on relatedBooks -> reverse lookup ("who points to this book?")
libraryDB.book_catalog.createIndex({ relatedBooks: 1 });

const result = libraryDB.book_catalog.bulkWrite(operations);

print("New documents: " + result.upsertedCount);
print("Total documents: " +
    libraryDB.book_catalog.countDocuments());