#!/usr/bin/env bash
# Aplica as migrações do Frappe e do LMS. Chamado pelo deploy a cada nova imagem.
set -euo pipefail
# shellcheck source=deploy/scripts/lib.sh
. "$(dirname "$0")/lib.sh"

if ! compose exec -T rocketin-backend test -d "sites/$SITE_NAME"; then
  echo "[migrate] Site $SITE_NAME ainda não existe; rode scripts/create-site.sh."
  exit 0
fi
bench_site migrate
compose restart rocketin-backend rocketin-worker rocketin-scheduler rocketin-websocket rocketin-frontend >/dev/null
echo "[migrate] Ok."
