#!/usr/bin/env bash
# Funções comuns aos scripts. Rodam a partir da pasta do projeto na VPS
# (/home/deploy/projetos/rocket-in), onde ficam o compose e o .env.

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
COMPOSE_FILES=(-f "$ROOT_DIR/docker-compose.prod.yml")
ENV_FILE="${ENV_FILE:-$ROOT_DIR/.env}"

if [ ! -f "$ENV_FILE" ]; then
  echo "Erro: $ENV_FILE não existe (veja .env.example)." >&2
  exit 1
fi
set -a
# shellcheck disable=SC1090
. "$ENV_FILE"
set +a
SITE_NAME="${SITE_NAME:-learn.injunior.dev}"

compose() {
  docker compose --env-file "$ENV_FILE" "${COMPOSE_FILES[@]}" "$@"
}

bench_site() {
  compose exec -T rocketin-backend bench --site "$SITE_NAME" "$@"
}
