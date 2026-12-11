#!/usr/bin/env bash
# Backup do site (banco + arquivos públicos/privados + site_config).
# Chamado pelo backup diário da infra: backup-hook.sh <dir-de-destino> <timestamp>
# Gera <timestamp>.rocketin.{database.sql.gz,files.tar.gz,private-files.tar.gz,site_config.json}
set -euo pipefail
# shellcheck source=deploy/scripts/lib.sh
. "$(dirname "$0")/lib.sh"

DEST="${1:?uso: backup-hook.sh <dir> <timestamp>}"
TS="${2:?uso: backup-hook.sh <dir> <timestamp>}"
TMP_IN_CONTAINER="/home/frappe/frappe-bench/sites/.hook-backup"
TMP_LOCAL="$(mktemp -d)"
trap 'rm -rf "$TMP_LOCAL"; compose exec -T rocketin-backend rm -rf "$TMP_IN_CONTAINER" >/dev/null 2>&1 || true' EXIT

compose exec -T rocketin-backend rm -rf "$TMP_IN_CONTAINER"
bench_site backup --with-files --compress --backup-path "$TMP_IN_CONTAINER" >/dev/null
compose cp "rocketin-backend:$TMP_IN_CONTAINER/." "$TMP_LOCAL/" >/dev/null

for f in "$TMP_LOCAL"/*; do
  case "$f" in
    *-database.sql.gz) kind=database.sql.gz ;;
    *-private-files.tgz) kind=private-files.tar.gz ;;
    *-files.tgz) kind=files.tar.gz ;;
    *-site_config_backup.json) kind=site_config.json ;;
    *) continue ;;
  esac
  install -m 600 "$f" "$DEST/$TS.rocketin.$kind"
  echo "[backup]   → rocketin $kind ($(du -h "$f" | cut -f1))"
done
