#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

"$ROOT/scripts/repositories/clone-all.sh" "$@"
"$ROOT/scripts/environment/initialize-local-environment.sh"
"$ROOT/scripts/environment/validate-environment.sh" "$ROOT/.env"
echo "Setup finished. Review docs/config/local-development.md before starting services."
echo "Start the ecosystem with: ./scripts/development/start.sh"
