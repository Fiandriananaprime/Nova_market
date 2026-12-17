#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
if command -v python3 >/dev/null 2>&1; then
  python3 "$ROOT/scripts/validation/validate_specs.py"
elif command -v python >/dev/null 2>&1; then
  python "$ROOT/scripts/validation/validate_specs.py"
else
  echo "Python 3 is required to validate specifications." >&2
  exit 1
fi
