# hotel-booking-infra

Terraform + database reliability assessment: AWS infrastructure design
(Internet → ALB → ECS/Fargate → RDS) plus a local, runnable database with
backup/restore and a query-optimizing index.

## Stack

Terraform, AWS, Docker Compose, PostgreSQL, GitHub Actions, Shell scripting.

## Repo layout

```
infra/
  modules/{network,ecs,rds}   reusable Terraform modules
  envs/{dev,prod}             environment-specific wiring, tfvars, backend
db/
  migrations/001_init.sql     schema + query index
  seed/seed.sql                150 seeded bookings + events
scripts/
  backup.sh / restore.sh      timestamped dump + verified restore
docker-compose.yml            local Postgres + placeholder app
app/                          placeholder container (nginx)
.github/workflows/            terraform fmt/init/validate/plan on PRs
```

## 1. Local database setup

```bash
docker compose up -d
docker compose logs -f postgres     # wait for "database system is ready"
```

Migrations and seed data run automatically on first container start (via
`docker-entrypoint-initdb.d`). To re-seed from scratch:

```bash
docker compose down -v
docker compose up -d
```

## 2. Terraform (per environment)

Real AWS deployment is not required for this assessment — validation is
via `fmt` / `init` / `validate` / `plan`.

```bash
cd infra/envs/dev      # or infra/envs/prod
terraform fmt -recursive
terraform init -backend=false     # skip backend since no real state bucket yet
terraform validate
terraform plan -refresh=false
```

To point at a real S3 backend, edit `backend.tf` with your bucket name and
run `terraform init` without `-backend=false`. Never commit real
`db_password` values — override with `TF_VAR_db_password` or a secrets
manager.

## 3. Query index

Target query:

```sql
SELECT org_id, status, COUNT(*), SUM(amount)
FROM hotel_bookings
WHERE city = 'delhi' AND created_at >= NOW() - INTERVAL '30 days'
GROUP BY org_id, status;
```

Index added:

```sql
CREATE INDEX idx_hotel_bookings_city_created_at
  ON hotel_bookings (city, created_at)
  INCLUDE (org_id, status, amount);
```

`city` is an equality filter and `created_at` is a range filter, so `city`
leads the composite index followed by `created_at` — this lets Postgres do a
direct index range scan to just the last-30-days rows for that city instead
of scanning the whole table. `org_id`, `status`, and `amount` are added as
`INCLUDE` columns (not part of the sort key) so the aggregate/group-by can be
answered as an **index-only scan**, without a heap fetch for every matching
row.

Verify with:

```bash
docker compose exec postgres psql -U hotel_admin -d hotel_booking -c \
"EXPLAIN ANALYZE
 SELECT org_id, status, COUNT(*), SUM(amount)
 FROM hotel_bookings
 WHERE city = 'delhi' AND created_at >= NOW() - INTERVAL '30 days'
 GROUP BY org_id, status;"
```

Look for `Index Scan` or `Index Only Scan` on `idx_hotel_bookings_city_created_at`
in the plan, not `Seq Scan`.

## 4. Backup and restore

```bash
./scripts/backup.sh
# -> backups/hotel_booking_<timestamp>.sql

./scripts/restore.sh
# restores into a fresh hotel_booking_restore database and prints row
# counts for hotel_bookings and booking_events as verification
```

A successful restore is confirmed when the printed row counts match what was
seeded (150 `hotel_bookings` rows, plus however many `booking_events` were
generated for them).

## 5. Notes from implementation 

- Built and tested on Windows 10 using Git Bash; shell scripts use
  `#!/usr/bin/env bash` and `set -euo pipefail` for portability.
- Line endings are enforced as LF via `.gitattributes` to avoid CRLF
  breaking the shell scripts when checked out on Windows.
- The Postgres init scripts are mounted as individual files (not whole
  directories) into `/docker-entrypoint-initdb.d/`, since the official
  Postgres image only auto-runs top-level files in that directory, sorted
  by filename — hence the `001_`/`002_` prefixes controlling run order.
