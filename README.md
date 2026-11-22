# Library Network, Polyglot Persistence Capstone
Advanced Databases (UEF11), Université Constantine 2

PostgreSQL object-relational core + MongoDB (catalog) + performance study.


## Run (from a clean state)
1. Put the course `docker-compose.yml` in this folder.
2. `docker compose down -v && docker compose up -d`
3. Load SQL in order (adapt container/db/user names to the lab):
```bash
for f in sql/0*.sql; do docker compose exec -T <pg-service> psql -U <user> -d <db> -v ON_ERROR_STOP=1 -f - < $f; done
```
4. Load MongoDB: `docker compose exec -T <mongo-service> mongosh < mongo/load_data.js`

## Git workflow
`git pull` before work, work only in your own files, commit small, push.
