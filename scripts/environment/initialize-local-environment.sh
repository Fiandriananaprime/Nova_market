#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
FORCE=0
UPDATE_MISSING=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    --force) FORCE=1; shift ;;
    --update-missing) UPDATE_MISSING=1; shift ;;
    -h|--help) echo "Usage: $0 [--force | --update-missing]"; exit 0 ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
done
if [ "$FORCE" -eq 1 ] && [ "$UPDATE_MISSING" -eq 1 ]; then
  echo "Choose either --force or --update-missing, not both." >&2
  exit 2
fi

EXAMPLE="$ROOT/.env.example"
TARGET="$ROOT/.env"
[ -f "$EXAMPLE" ] || { echo "Missing template: $EXAMPLE" >&2; exit 1; }

python3 - "$EXAMPLE" "$TARGET" "$FORCE" "$UPDATE_MISSING" <<'PY'
import base64
import secrets
import sys
from pathlib import Path

example_path, target_path = Path(sys.argv[1]), Path(sys.argv[2])
force = sys.argv[3] == "1"
update_missing = sys.argv[4] == "1"

def parse(path):
    keys = set()
    values = {}
    lines = path.read_text(encoding="utf-8").splitlines()
    for line in lines:
        s = line.strip()
        if not s or s.startswith("#") or "=" not in s:
            continue
        key, value = s.split("=", 1)
        if key.strip().replace("_", "").isalnum():
            keys.add(key.strip())
            values[key.strip()] = value.strip()
    return lines, keys, values

template_lines, template_keys, _ = parse(example_path)
generated = {}
target = Path(target_path)
if target.exists() and not force:
    existing_lines, existing_keys, existing_values = parse(target)
    missing = [k for k in template_keys if k not in existing_keys]
    order = list(template_keys)
    missing_sorted = sorted(missing, key=lambda k: order.index(k))
    if not missing:
        print(f"Preserved existing .env at {target_path}; it contains every template key.")
        sys.exit(0)
    if not update_missing:
        print(f"Preserved existing .env. Missing template keys: {', '.join(missing_sorted)}.", file=sys.stderr)
        print("Rerun with --update-missing to append only missing keys.", file=sys.stderr)
        sys.exit(0)

def token(n=32):
    return base64.urlsafe_b64encode(secrets.token_bytes(n)).decode().rstrip("=")

def key32():
    return base64.b64encode(secrets.token_bytes(32)).decode()

pg_pass = token()
ts_pass = token()
rabbit_user = "nova"
rabbit_pass = token()
if target.exists() and update_missing:
    _, _, existing_values = parse(target)
    pg_pass = existing_values.get("POSTGRES_PASSWORD") or pg_pass
    ts_pass = existing_values.get("TIMESCALE_PASSWORD") or ts_pass
    rabbit_user = existing_values.get("RABBITMQ_USER") or rabbit_user
    rabbit_pass = existing_values.get("RABBITMQ_PASSWORD") or rabbit_pass
from urllib.parse import quote
rb_url = f"amqp://{quote(rabbit_user, safe='')}:{quote(rabbit_pass, safe='')}@rabbitmq:5672"
generated = {
    "POSTGRES_PASSWORD": pg_pass,
    "TIMESCALE_PASSWORD": ts_pass,
    "RABBITMQ_PASSWORD": rabbit_pass,
    "RABBITMQ_URL": rb_url,
    "COOKIE_SECRET": token(),
    "INTERNAL_SERVICE_TOKEN": token(),
    "TOTP_ENCRYPTION_KEY": key32(),
    "USER_AUTH_SECRET": token(),
    "MOCK_ADMIN_TOKEN": token(),
    "MOCK_PROVIDER_API_KEY": token(),
    "MVOLA_CALLBACK_TOKEN": token(),
    "OTP_SECRET": token(),
    "PAYOUT_ENCRYPTION_KEY": key32(),
    "STRIPE_WEBHOOK_SECRET": "whsec_" + token(),
}

def apply(lines, keys_to_set):
    out = []
    seen = set()
    for line in lines:
        s = line.strip()
        if s and not s.startswith("#") and "=" in s:
            key = s.split("=", 1)[0].strip()
            if key in keys_to_set:
                out.append(f"{key}={generated.get(key, '')}")
                seen.add(key)
                continue
        out.append(line)
    return out, seen

if target.exists() and not force:
    existing_lines, existing_keys, existing_values = parse(target)
    missing = sorted([k for k in template_keys if k not in existing_keys], key=lambda k: list(template_keys).index(k))
    # Append missing template keys only; preserve every existing value.
    final = list(existing_lines)
    for key in missing:
        if key in generated:
            final.append(f"{key}={generated[key]}")
        else:
            for line in template_lines:
                if line.split("=", 1)[0].strip() == key:
                    final.append(line)
                    break
    target.write_text("\n".join(final) + "\n", encoding="utf-8")
    print(f"Appended {len(missing)} missing template keys to {target_path} without changing existing values.")
else:
    lines, seen = apply(template_lines, set(generated))
    for key in generated:
        if key not in seen:
            print(f"Required key is missing from the environment template: {key}", file=sys.stderr)
            sys.exit(1)
    target.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"Created local development environment at {target_path}. External credentials remain unset.")
PY
