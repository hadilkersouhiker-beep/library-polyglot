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
Check that the container is running (it should become "healthy"):
```bash
docker ps
```
Make sure the "library-polyglot-postgres" container is running.

The `./sql` folder is mounted in `/docker-entrypoint-initdb.d`, so PostgreSQL runs all the `.sql` files automatically, in alphabetical order, **only the first time the database is created**. Credentials: user `student`, password `student`, database `advdb`.

2. Re-run everything from zero

If you change a script and want to execute it again, delete the volume and restart:
```bash
docker compose --profile sql down -v
docker compose --profile sql up -d --wait

```
The first start takes a little longer because `06_seed_perf.sql` generates about 500,000 loans.

3. Verify the Dataset

Connect to PostgreSQL:
```bash
docker exec -it library-polyglot-postgres psql -U student -d advdb
```
Inside "psql", execute:
```sql
\dt
SELECT count(*) FROM title;   -- 10000
SELECT count(*) FROM copy;    -- 5000
SELECT count(*) FROM member;  -- 1000
SELECT count(*) FROM loan;    -- 500000
```

4. Execute a script manually

Copy the file into the container and run it with `psql`:
```bash
docker cp .\sql\03_borrow_copy.sql library-polyglot-postgres:/tmp/03_borrow_copy.sql
docker exec -it library-polyglot-postgres psql -U student -d advdb -f /tmp/03_borrow_copy.sql
```

## SQL scripts

| File | Content |
|------|---------|
| `01_schema.sql` | Composite type, array column, table inheritance, 3NF tables, constraints, unique partial indexes, audit table |
| `02_logic.sql` | 2 functions + 1 audit trigger |
| `03_borrow_copy.sql` | Stored procedures `borrow_copy` and `return_copy` (row lock against double booking) |
| `04_views.sql` | A view and a materialized view |
| `05_security.sql` | Roles, GRANT/REVOKE, Row-Level Security |
| `06_seed_perf.sql` | Test data generated with `generate_series` (about 500k loans) |

The detailed explanation of each script is in [`sql/documentation/sql_explanation.md`](sql/documentation/sql_explanation.md).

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

- The scripts are not idempotent (`CREATE TYPE`, `CREATE TABLE`...). To run them again, wipe the volume with `down -v`.
- The audit trigger is disabled during the bulk load in `06_seed_perf.sql` and enabled again at the end, otherwise 500k extra rows would be written to `audit_log`.
- Inside `docker-entrypoint-initdb.d`, only `.sql` and `.sh` files are executed. The `documentation` folder is ignored.

---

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
