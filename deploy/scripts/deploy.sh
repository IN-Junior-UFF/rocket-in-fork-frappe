#!/usr/bin/env bash
# Sobe uma imagem nova e aplica as migrações. Chamado pelo workflow Rocket-IN CI/CD;
# também serve para rollback manual: ./scripts/deploy.sh ghcr.io/in-junior-uff/rocket-in:sha-xxxxxxx
# Se GHCR_TOKEN estiver definido, loga no GHCR só para o pull e sai em seguida.
set -euo pipefail
# shellcheck source=deploy/scripts/lib.sh
. "$(dirname "$0")/lib.sh"

NEW_IMAGE="${1:?uso: deploy.sh <imagem>}"

if grep -q '^IMAGE=' "$ENV_FILE"; then
  sed -i "s|^IMAGE=.*|IMAGE=$NEW_IMAGE|" "$ENV_FILE"
else
  echo "IMAGE=$NEW_IMAGE" >> "$ENV_FILE"
fi
export IMAGE="$NEW_IMAGE"

if [ -n "${GHCR_TOKEN:-}" ]; then
  printf '%s\n' "$GHCR_TOKEN" | docker login ghcr.io -u "${GHCR_USER:?defina GHCR_USER}" --password-stdin >/dev/null
  trap 'docker logout ghcr.io >/dev/null 2>&1 || true' EXIT
fi
compose pull --quiet
[ -n "${GHCR_TOKEN:-}" ] && docker logout ghcr.io >/dev/null

compose up -d --remove-orphans --wait --wait-timeout 300
"$(dirname "$0")/migrate.sh"
docker image prune -f --filter "label=org.opencontainers.image.source=https://github.com/IN-Junior-UFF/rocket-in" >/dev/null
echo "[deploy] $NEW_IMAGE no ar."
