#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
ENV_FILE="${ENV_FILE:-$ROOT/.env}"
[ -f "$ENV_FILE" ] || ENV_FILE="$ROOT/.env.example"
if ! docker info >/dev/null 2>&1; then
  echo "Docker daemon is not reachable." >&2
  exit 1
fi
TAIL=200
FOLLOW=()
SERVICES=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    -f|--follow) FOLLOW=(-f); shift ;;
    -n|--tail) TAIL="$2"; shift 2 ;;
    -h|--help) echo "Usage: $0 [-f] [-n LINES] [service ...]"; exit 0 ;;
    *) SERVICES+=("$1"); shift ;;
  esac
done
args=(--env-file "$ENV_FILE" -f "$ROOT/docker-compose.yml" logs "--tail=$TAIL")
args+=("${FOLLOW[@]}")
if [ "${#SERVICES[@]}" -gt 0 ]; then args+=("${SERVICES[@]}"); fi
exec docker compose "${args[@]}"
