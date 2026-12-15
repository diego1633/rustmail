#!/usr/bin/env bash
set -euo pipefail

# Backup cifrado diario de RustMail (retención de 14 días)
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="${BACKUP_DIR:-/var/backups/rustmail-ws}"
DATE="$(date -u +%Y%m%d-%H%M%S)"
mkdir -p "$BACKUP_DIR"
chmod 700 "$BACKUP_DIR"

cd "$DIR"
docker compose exec -T rustmail rustmail-cli backup create --out "/tmp/rustmail-${DATE}.enc"
docker compose cp "rustmail:/tmp/rustmail-${DATE}.enc" "${BACKUP_DIR}/rustmail-${DATE}.enc"
docker compose exec -T rustmail rm -f "/tmp/rustmail-${DATE}.enc"
chmod 600 "${BACKUP_DIR}/rustmail-${DATE}.enc"

# Retener solo los últimos 14 backups cifrados
find "$BACKUP_DIR" -name 'rustmail-*.enc' -type f -mtime +14 -delete
echo "[+] Backup cifrado guardado en ${BACKUP_DIR}/rustmail-${DATE}.enc"
