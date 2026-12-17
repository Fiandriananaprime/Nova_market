#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
ENV_FILE="${1:-$ROOT/.env}"
[ -f "$ENV_FILE" ] || ENV_FILE="$ROOT/.env.example"

set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
set +a
port() { local name="$1" fallback="$2"; local value="${!name:-$fallback}"; echo "$value"; }

checks=(
  "API Gateway|http://localhost:$(port GATEWAY_PORT 3000)/health"
  "Auth service|http://localhost:$(port AUTH_PORT 3001)/health"
  "User service|http://localhost:$(port USER_PORT 3002)/health"
  "Product service|http://localhost:$(port PRODUCT_PORT 3003)/health"
  "Store service|http://localhost:$(port STORE_PORT 3004)/health"
  "Order service|http://localhost:$(port ORDER_PORT 3005)/actuator/health"
  "Payment service|http://localhost:$(port PAYMENT_PORT 3006)/actuator/health"
  "Delivery service|http://localhost:$(port DELIVERY_PORT 3007)/actuator/health"
  "Admin service|http://localhost:$(port ADMIN_SERVICE_PORT 3008)/health"
  "Notification service|http://localhost:$(port NOTIFICATION_PORT 3009)/health"
  "MockMobileProvider|http://localhost:$(port MOCK_PROVIDER_PORT 4010)/health"
  "Buyer frontend|http://localhost:$(port BUYER_FRONTEND_PORT 5173)/"
  "Seller frontend|http://localhost:$(port SELLER_FRONTEND_PORT 5174)/"
  "Admin frontend|http://localhost:$(port ADMIN_FRONTEND_PORT 5175)/"
  "MockWallet|http://localhost:$(port MOCK_WALLET_PORT 5176)/"
  "Mailpit UI|http://localhost:$(port MAILPIT_UI_PORT 8025)/"
)

failed=0
for entry in "${checks[@]}"; do
  name="${entry%%|*}"
  url="${entry#*|}"
  if command -v curl >/dev/null 2>&1; then
    code="$(curl -sS -o /dev/null -w '%{http_code}' --max-time 5 "$url" 2>/dev/null || true)"
  else
    code="$(python3 - "$url" <<'PY' 2>/dev/null || true
import sys, urllib.request
try:
    with urllib.request.urlopen(sys.argv[1], timeout=5) as response:
        print(response.status)
except urllib.error.HTTPError as exc:
    print(exc.code)
except Exception:
    print("000")
PY
)"
  fi
  if [ "$code" != "000" ] && [ -n "$code" ] && [ "$code" -lt 500 ]; then
    printf '%-24s %s  HTTP %s\n' "$name" "OK" "$code"
  else
    printf '%-24s %s  HTTP %s\n' "$name" "UNREACHABLE" "${code:-000}"
    failed=$((failed + 1))
  fi
done
echo "Health summary: $(( ${#checks[@]} - failed )) reachable, $failed unreachable or erroring."
[ "$failed" -eq 0 ]
