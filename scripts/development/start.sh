#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
DEV=0
BUILD=1
SERVICES=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    --dev) DEV=1; shift ;;
    --no-build) BUILD=0; shift ;;
    -h|--help) echo "Usage: $0 [--dev] [--no-build] [service ...]"; exit 0 ;;
    --env-file) ENV_FILE="$2"; shift 2 ;;
    *) SERVICES+=("$1"); shift ;;
  esac
done
ENV_FILE="${ENV_FILE:-$ROOT/.env}"
if [ ! -f "$ENV_FILE" ]; then
  echo "No local .env found; generating one from .env.example."
  "$ROOT/scripts/environment/initialize-local-environment.sh"
fi
if ! "$ROOT/scripts/environment/validate-environment.sh" "$ENV_FILE"; then
  echo "Environment validation failed. Fix .env before starting the stack." >&2
  exit 1
fi
if ! docker info >/dev/null 2>&1; then
  echo "Docker daemon is not reachable. Start Docker Engine / Docker Desktop, then retry." >&2
  exit 1
fi
compose=(docker compose --env-file "$ENV_FILE" -f "$ROOT/docker-compose.yml")
if [ "$DEV" -eq 1 ]; then compose+=(-f "$ROOT/docker-compose.dev.yml"); fi
compose+=(up -d)
if [ "$BUILD" -eq 1 ]; then compose+=(--build); fi
if [ "${#SERVICES[@]}" -gt 0 ]; then compose+=("${SERVICES[@]}"); fi
"${compose[@]}"
echo "Stack started. Check status with ./scripts/development/status.sh and health with ./scripts/development/health.sh."
