#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
ENV_FILE="$ROOT/.env"
if [ ! -f "$ENV_FILE" ]; then
  echo "Missing .env. Run scripts/environment/initialize-local-environment.sh first." >&2
  exit 1
fi

set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
set +a
PG_USER="${POSTGRES_USER:-nova}"
OUT="${1:-$ROOT/backups/$(date +%Y%m%d-%H%M%S)}"
mkdir -p "$OUT"
failures=0
for db in nova_auth_service nova_user_service nova_product_service nova_store_service nova_order_service nova_payment_service nova_delivery_service nova_admin_service nova_notification_service novamarket_exports mock_mobile_provider; do
  remote="/tmp/$db.dump"
  if docker compose --env-file "$ENV_FILE" -f "$ROOT/docker-compose.yml" exec -T postgres sh -c "pg_dump -U $PG_USER -Fc -d $db -f $remote"; then
    if docker cp "nova-postgres:$remote" "$OUT/$db.dump"; then
      echo "Backed up $db"
    else
      echo "docker cp failed for $db" >&2
      failures=$((failures + 1))
    fi
    docker compose --env-file "$ENV_FILE" -f "$ROOT/docker-compose.yml" exec -T postgres rm -f "$remote" >/dev/null || true
  else
    echo "pg_dump failed for $db (database may not exist)" >&2
    failures=$((failures + 1))
  fi
done
echo "Backup directory: $OUT ($failures failure(s))."
[ "$failures" -eq 0 ]
