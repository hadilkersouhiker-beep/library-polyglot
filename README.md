# Library Network, Polyglot Persistence Capstone
Advanced Databases (UEF11), Université Constantine 2

PostgreSQL object-relational core + MongoDB (catalog) + performance study.


## Run (from a clean state)
The project has two parts: **PostgreSQL** (relational core, `sql/` folder) and **MongoDB** (book catalog, `nosql/` folder). Both are linked through the book ISBN.

| Part | Folder | Engine | Docker profile |
|------|--------|--------|----------------|
| SQL | `sql/` | PostgreSQL 18 | `sql` |
| NoSQL | `nosql/` | MongoDB 8 | `doc` |

---


# PostgreSQL Setup and Execution

Prerequisites

- Docker Desktop installed and running.
- The "library-polyglot" project cloned from GitHub.

1. Start PostgreSQL

Open PowerShell inside the "library-polyglot" project folder and run:
```bash
docker compose --profile sql up -d --wait
```
Check that the containers are running:
```bash
docker ps
```
Make sure the "library-polyglot-postgres" container is running.

The scripts of the "sql" folder (`01_schema.sql` to `06_seed_perf.sql`) are executed automatically, in order, the first time the container starts. This creates the schema, the functions, the trigger, the views, the roles and inserts the test data (about 500,000 loans), so the first start can take a little time.

2. Verify the Dataset

Connect to PostgreSQL:
```bash
docker exec -it library-polyglot-postgres psql -U student -d advdb
```
Inside "psql", execute:
```sql
\dt
SELECT count(*) FROM title;
SELECT count(*) FROM loan;
```
Expected counts: "10000" titles and "500000" loans.

3. Execute a Script Manually

Exit psql:
```sql
\q
```
Copy the script into the container (example with the borrow procedure):
```bash
docker cp .\sql\03_borrow_copy.sql library-polyglot-postgres:/tmp/03_borrow_copy.sql
```
Execute it:
```bash
docker exec -it library-polyglot-postgres psql -U student -d advdb -f /tmp/03_borrow_copy.sql
```
### Quick tests

Double booking protection (two `psql` sessions, see the demo at the end of `03_borrow_copy.sql`):
```sql
-- Session A
BEGIN; CALL borrow_copy(1, 1);   -- do not commit yet
-- Session B
BEGIN; CALL borrow_copy(2, 1);   -- blocks, waiting for A
-- Session A
COMMIT;                          -- B now fails: Copy 1 is not available
```

Row-Level Security (a member only sees their own rows):
```sql
SET ROLE app_read;
SET app.member_id = '1';
SELECT * FROM loan;              -- only the loans of member 1
RESET ROLE;
```

Audit trigger:
```sql
CALL borrow_copy(1, 2);
SELECT * FROM audit_log ORDER BY audit_id DESC LIMIT 1;
```
Notes:

- Run the commands from the project folder.
- The PostgreSQL container must be running before executing the commands.
- The scripts run only the first time. To start again from zero, delete the data and restart:
```bash
docker compose --profile sql down -v
docker compose --profile sql up -d
```
- The database name is "advdb", the user is "student" and the password is "student".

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
