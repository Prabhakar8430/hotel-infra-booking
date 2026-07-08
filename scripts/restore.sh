#!/usr/bin/env bash
set -euo pipefail

# Restores a backup into a fresh database ("hotel_booking_restore") inside the
# same running postgres container, then verifies row counts to confirm the
# restore worked. Usage:
#   ./scripts/restore.sh                 # restores the most recent backup
#   ./scripts/restore.sh path/to/file.sql

CONTAINER_NAME="hotel_booking_db"
DB_USER="hotel_admin"
RESTORE_DB="hotel_booking_restore"
BACKUP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/backups"

BACKUP_FILE="${1:-}"
if [[ -z "${BACKUP_FILE}" ]]; then
    BACKUP_FILE="$(ls -t "${BACKUP_DIR}"/hotel_booking_*.sql 2>/dev/null | head -n1)"
fi

if [[ -z "${BACKUP_FILE}" || ! -f "${BACKUP_FILE}" ]]; then
    echo "No backup file found. Run scripts/backup.sh first, or pass a path." >&2
    exit 1
fi

echo "Restoring from: ${BACKUP_FILE}"

echo "Dropping and recreating ${RESTORE_DB}..."
docker exec -t "${CONTAINER_NAME}" psql -U "${DB_USER}" -d postgres \
    -c "DROP DATABASE IF EXISTS ${RESTORE_DB};"
docker exec -t "${CONTAINER_NAME}" psql -U "${DB_USER}" -d postgres \
    -c "CREATE DATABASE ${RESTORE_DB};"

echo "Loading dump into ${RESTORE_DB}..."
docker exec -i "${CONTAINER_NAME}" psql -U "${DB_USER}" -d "${RESTORE_DB}" \
    < "${BACKUP_FILE}"

echo ""
echo "Verifying restore — row counts in ${RESTORE_DB}:"
docker exec -t "${CONTAINER_NAME}" psql -U "${DB_USER}" -d "${RESTORE_DB}" -c \
    "SELECT
        (SELECT COUNT(*) FROM hotel_bookings) AS hotel_bookings_rows,
        (SELECT COUNT(*) FROM booking_events) AS booking_events_rows;"

echo "Restore verification complete."
