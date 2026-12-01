# Library Network, Polyglot Persistence Capstone
Advanced Databases (UEF11), Université Constantine 2

PostgreSQL object-relational core + MongoDB (catalog) + performance study.


## Run (from a clean state)

# MongoDB Setup and Execution

Prerequisites

- Docker Desktop installed and running.
- The professor's Docker Lab.
- The "library-polyglot" project cloned from GitHub.

1. Start the Docker Lab

Open PowerShell inside the "advdb-lab" folder and run:
```bash
docker compose --profile sql up -d
```
Check that the containers are running:
```bash
docker ps
```
Make sure the "advdb-mongo" container is running.

2. Load the MongoDB Dataset

Open PowerShell inside the "library-polyglot" project folder.

Copy the seed file into the MongoDB container:
```bash
docker cp .\nosql\data\seed.js advdb-mongo:/tmp/seed.js
```
Execute the seed file:
```bash
docker exec -it advdb-mongo mongosh -u student -p --authenticationDatabase admin --file /tmp/seed.js
```
Enter the password provided by the professor. "student"

This script creates the "library_network" database, the "book_catalog" collection, and inserts 10,000 documents.

3. Verify the Dataset

Connect to MongoDB:
```bash
docker exec -it advdb-mongo mongosh -u student -p --authenticationDatabase admin
```
Inside "mongosh", execute:
```bash
use library_network
show collections
db.book_catalog.countDocuments()
```
Expected document count: "10000".

4. Execute MongoDB Queries

Exit mongosh:
```bash
exit
```
Copy the queries file:
```bash
docker cp .\nosql\queries\queries.js advdb-mongo:/tmp/queries.js
```
Execute the queries:
```bash
docker exec -it advdb-mongo mongosh -u student -p --authenticationDatabase admin --file /tmp/queries.js
```
Enter the password when prompted.

The queries will execute and display their results in the terminal.

Notes:

- Run the commands from the appropriate project folder.
- The MongoDB container must be running before executing the commands.
- The seed script uses "upsert", so it can be executed again without creating duplicate ISBN documents.
- The database name is "library_network" and the collection name is "book_catalog".
## Git workflow
`git pull` before work, work only in your own files, commit small, push.
