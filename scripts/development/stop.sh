#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
ENV_FILE="${ENV_FILE:-$ROOT/.env}"
[ -f "$ENV_FILE" ] || ENV_FILE="$ROOT/.env.example"
VOLUMES=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    --volumes) VOLUMES=1; shift ;;
    -h|--help) echo "Usage: $0 [--volumes]"; exit 0 ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
done
if ! docker info >/dev/null 2>&1; then
  echo "Docker daemon is not reachable." >&2
  exit 1
fi
if [ "$VOLUMES" -eq 1 ]; then
  echo "WARNING: --volumes deletes named PostgreSQL, TimescaleDB, RabbitMQ and Redis volumes."
  read -r -p "Type DELETE to confirm volume deletion: " answer
  if [ "$answer" != "DELETE" ]; then
    echo "Volume deletion cancelled. Running a normal stop instead."
    VOLUMES=0
  fi
fi
args=(--env-file "$ENV_FILE" -f "$ROOT/docker-compose.yml" down --remove-orphans)
if [ "$VOLUMES" -eq 1 ]; then args+=(--volumes); fi
docker compose "${args[@]}"
echo "Stack stopped. Named volumes are retained unless --volumes was confirmed."
