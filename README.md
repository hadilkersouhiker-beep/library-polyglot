# Library Network, Polyglot Persistence Capstone
Advanced Databases (UEF11), Université Constantine 2
PostgreSQL object-relational core + MongoDB (catalog) + performance study.

## About the project
This project is a management system for a network of libraries with several branches. It keeps track of books and their physical copies, members, loans and reservations.
It is built on a PostgreSQL object-relational core (Component A), which enforces the business rules, handles concurrent borrowing safely and controls access to data. It is extended with a MongoDB book catalog (Component B) that stores descriptions, tags, topics and related books, linked to PostgreSQL by the ISBN. Finally, the performance of key queries is measured before and after indexing (Component C).

## Repository structure

| Folder | Content |
|---|---|
| `sql/` | Schema, PL/pgSQL logic, borrow operation, views, security, seed |
| `nosql/` | MongoDB design, seed, queries, justification, screenshots |
| `performance/` | Tuning scripts and before/after results |
| `bonus/` | Citus cluster, script and results |
| `report/` | Report, ER schema, notes |


## Run (from a clean state)
The project has two parts: **PostgreSQL** (relational core, `sql/` folder) and **MongoDB** (book catalog, `nosql/` folder). Both are linked through the book ISBN.

| Part | Folder | Engine | Docker profile |
|------|--------|--------|----------------|
| SQL | `sql/` | PostgreSQL 18 | `sql` |
| NoSQL | `nosql/` | MongoDB 8 | `doc` |

## Credentials

| Service | User | Password | Database |
|---|---|---|---|
| PostgreSQL | student | student | advdb |
| MongoDB | student | student | library_network |

MongoDB authentication database: `admin`. These credentials are for local development only.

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

1. Start MongoDB

From the "library-polyglot" project folder:
```bash
docker compose --profile doc up -d
```
The files in `nosql/data/` are mounted as init scripts, so `seed.js` runs automatically the first time the container starts.

2. Load the dataset manually (only if needed)

The script uses "upsert", so it can be run again without creating duplicates.
```bash
docker cp .\nosql\data\seed.js library-polyglot-mongo:/tmp/seed.js
docker exec -it library-polyglot-mongo mongosh -u student -p student --authenticationDatabase admin --file /tmp/seed.js
```

3. Verify the Dataset

```bash
docker exec -it library-polyglot-mongo mongosh -u student -p student --authenticationDatabase admin
```
Inside "mongosh":
```javascript
use library_network
db.book_catalog.countDocuments()   // expected: 10000
exit
```

4. Execute MongoDB Queries

```bash
docker cp .\nosql\queries\queries.js library-polyglot-mongo:/tmp/queries.js
docker exec -it library-polyglot-mongo mongosh -u student -p student --authenticationDatabase admin --file /tmp/queries.js
```

---

# Performance and Tuning Study

The scripts in `performance/sql/` are **not** run automatically. Start PostgreSQL first, then:
```bash
docker cp .\performance\sql library-polyglot-postgres:/tmp/perf
docker exec -it library-polyglot-postgres psql -U student -d advdb -f /tmp/perf/00_data_check.sql
docker exec -it library-polyglot-postgres psql -U student -d advdb -f /tmp/perf/01_loan_performance.sql
docker exec -it library-polyglot-postgres psql -U student -d advdb -f /tmp/perf/02_reservation_performance.sql
docker exec -it library-polyglot-postgres psql -U student -d advdb -f /tmp/perf/03_array_gin_performance.sql
```
For a true "before" measure with scripts 01 and 03, start from a fresh database (`down -v`), because they keep their index.

| Query | Index | Before | After | Speedup |
|---|---|---:|---:|---:|
| Q1: latest 20 loans of a member | B-tree `(member_id, borrowed_on DESC)` | 102.266 ms | 0.422 ms | ~242x |
| Q2a: fulfilled reservations of a title | B-tree `(title_id, status)` | 1.946 ms | 0.353 ms | ~5.5x |
| Q2b: pending reservations of a title | same | 0.240 ms | 0.029 ms | ~8x |
| Q3: titles by format | GIN on `editions_formats` | 3.726 ms | 0.852 ms | ~4.4x |

Full plans are in `performance/results/`. Times depend on the machine and cache.

---

# Bonus: Citus Distribution

A separate cluster (1 coordinator + 2 workers, port 5434):
```bash
docker compose -f bonus/docker-compose.citus.yml up -d
docker cp .\bonus\04_bonus_citus.sql citus_coordinator:/tmp/04.sql
docker exec -it citus_coordinator psql -U student -d advdb -f /tmp/04.sql
docker compose -f bonus/docker-compose.citus.yml down -v
```
Results are in `bonus/bonus_citus_results.txt`.

