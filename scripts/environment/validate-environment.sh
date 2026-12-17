#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
ENV_FILE="${1:-$ROOT/.env}"

if [ ! -f "$ENV_FILE" ]; then
  echo "Environment file not found: $ENV_FILE" >&2
  echo "Run scripts/environment/initialize-local-environment.sh first." >&2
  exit 1
fi

python3 - "$ROOT/.env.example" "$ENV_FILE" <<'PY'
import sys
from pathlib import Path

example_path, env_path = Path(sys.argv[1]), Path(sys.argv[2])

def parse(path):
    values = {}
    for raw in path.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        if key.strip().replace("_", "").isalnum():
            values[key.strip()] = value.strip()
    return values

values = parse(env_path)
template = parse(example_path) if example_path.exists() else {}
errors, warnings = [], []

required = [
    "POSTGRES_USER", "POSTGRES_PASSWORD", "POSTGRES_PORT",
    "RABBITMQ_USER", "RABBITMQ_PASSWORD", "RABBITMQ_URL",
    "COOKIE_SECRET", "INTERNAL_SERVICE_TOKEN", "TOTP_ENCRYPTION_KEY",
    "USER_AUTH_SECRET", "MOCK_ADMIN_TOKEN", "MOCK_PROVIDER_API_KEY",
    "MVOLA_CALLBACK_TOKEN", "OTP_SECRET", "PAYOUT_ENCRYPTION_KEY",
]
secrets = ["COOKIE_SECRET", "INTERNAL_SERVICE_TOKEN", "USER_AUTH_SECRET", "MOCK_ADMIN_TOKEN",
           "MOCK_PROVIDER_API_KEY", "MVOLA_CALLBACK_TOKEN", "OTP_SECRET"]
for key in required:
    if not values.get(key):
        errors.append(f"Missing required key: {key}")
    elif "replace-with" in values[key] or "changeme" in values[key] or "[TEMPLATE]" in values[key]:
        errors.append(f"Placeholder retained for: {key}")
for key in secrets:
    if key in values and len(values[key]) < 32:
        errors.append(f"Secret value is shorter than 32 characters: {key}")
for key in ("TOTP_ENCRYPTION_KEY", "PAYOUT_ENCRYPTION_KEY"):
    if key in values:
        try:
            import base64
            if len(base64.b64decode(values[key], validate=True)) != 32:
                errors.append(f"Key must decode to 32 bytes: {key}")
        except Exception:
            errors.append(f"Key is not valid base64: {key}")

missing_template = sorted(k for k in template if k not in values)
if missing_template:
    warnings.append("Template keys absent from local .env (optional or newly added): " + ", ".join(missing_template))

ports = ["POSTGRES_PORT", "TIMESCALE_PORT", "RABBITMQ_PORT", "RABBITMQ_MANAGEMENT_PORT", "REDIS_PORT",
         "MAILPIT_SMTP_PORT", "MAILPIT_UI_PORT", "GATEWAY_PORT", "AUTH_PORT", "USER_PORT", "PRODUCT_PORT",
         "STORE_PORT", "ORDER_PORT", "PAYMENT_PORT", "DELIVERY_PORT", "ADMIN_SERVICE_PORT",
         "NOTIFICATION_PORT", "EXPORT_PORT", "MOCK_PROVIDER_PORT", "MOCK_WALLET_PORT",
         "BUYER_FRONTEND_PORT", "SELLER_FRONTEND_PORT", "ADMIN_FRONTEND_PORT"]
seen = {}
for key in ports:
    if not values.get(key):
        continue
    try:
        port = int(values[key])
        if not 1 <= port <= 65535:
            raise ValueError
    except ValueError:
        errors.append(f"Invalid TCP port for {key}: {values[key]}")
        continue
    if port in seen:
        errors.append(f"Port conflict: {key} and {seen[port]} both use {port}")
    else:
        seen[port] = key

for warning in warnings:
    print(f"WARNING: {warning}", file=sys.stderr)
for error in errors:
    print(f"ERROR: {error}", file=sys.stderr)
print(f"Environment validation: {len(errors)} error(s), {len(warnings)} warning(s). Checked {len(values)} keys in {env_path}.")
sys.exit(1 if errors else 0)
PY
