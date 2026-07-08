#!/usr/bin/env bash
set -euo pipefail

# Creates a timestamped dump of the local hotel_booking database running in
# the postgres compose service.

CONTAINER_NAME="hotel_booking_db"
DB_NAME="hotel_booking"
DB_USER="hotel_admin"
BACKUP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/backups"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
BACKUP_FILE="${BACKUP_DIR}/hotel_booking_${TIMESTAMP}.sql"

mkdir -p "${BACKUP_DIR}"

echo "Backing up ${DB_NAME} from container ${CONTAINER_NAME}..."

docker exec -t "${CONTAINER_NAME}" \
    pg_dump -U "${DB_USER}" -d "${DB_NAME}" --format=plain --no-owner \
    > "${BACKUP_FILE}"

if [[ -s "${BACKUP_FILE}" ]]; then
    echo "Backup complete: ${BACKUP_FILE}"
    echo "Size: $(du -h "${BACKUP_FILE}" | cut -f1)"
else
    echo "Backup failed: output file is empty" >&2
    rm -f "${BACKUP_FILE}"
    exit 1
fi
