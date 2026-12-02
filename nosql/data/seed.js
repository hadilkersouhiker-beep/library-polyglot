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

libraryDB.book_catalog.createIndex(
    { isbn: 1 },
    { unique: true }
);

const result = libraryDB.book_catalog.bulkWrite(operations);

print("New documents: " + result.upsertedCount);
print("Total documents: " +
    libraryDB.book_catalog.countDocuments());