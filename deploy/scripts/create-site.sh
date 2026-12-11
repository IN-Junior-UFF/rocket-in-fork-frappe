#!/usr/bin/env bash
# Cria o site do Rocket{IN} no MariaDB da infra (uma vez por ambiente).
set -euo pipefail
# shellcheck source=deploy/scripts/lib.sh
. "$(dirname "$0")/lib.sh"

: "${MARIADB_ROOT_PASSWORD:?defina MARIADB_ROOT_PASSWORD no .env (o mesmo do injunior-infra)}"
: "${ADMIN_PASSWORD:?defina ADMIN_PASSWORD no .env}"

if compose exec -T rocketin-backend test -d "sites/$SITE_NAME"; then
  echo "[create-site] $SITE_NAME já existe, nada a fazer."
  exit 0
fi

echo "[create-site] Criando $SITE_NAME..."
compose exec -T rocketin-backend bench new-site "$SITE_NAME" \
  --mariadb-user-host-login-scope='%' \
  --db-root-username root \
  --db-root-password "$MARIADB_ROOT_PASSWORD" \
  --admin-password "$ADMIN_PASSWORD" \
  --install-app payments \
  --install-app lms

bench_site set-config host_name "https://$SITE_NAME"
bench_site enable-scheduler
compose restart rocketin-backend rocketin-worker rocketin-scheduler rocketin-websocket rocketin-frontend >/dev/null

echo "[create-site] Pronto: https://$SITE_NAME (usuário Administrator)."
