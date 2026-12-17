#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
DESTINATION="$(cd "$ROOT/.." && pwd)"
BRANCH=""
SELECTED=()

CATALOG=$(cat <<'EOF'
nova-auth-service|nova_auth_service|https://github.com/Fiandriananaprime/nova-auth-service.git|dev
Nova_user_service|Nova_user_service|https://github.com/Fiandriananaprime/Nova_user_service.git|dev
Nova_product_service|Nova_product_service|https://github.com/Fiandriananaprime/Nova_product_service.git|dev
Nova_store_service|Nova_store_service|https://github.com/Fiandriananaprime/Nova_store_service.git|dev
Nova_order_service|Nova_order_service|https://github.com/Fiandriananaprime/Nova_order_service.git|dev
Nova_payment_service|Nova_payment_service|https://github.com/Fiandriananaprime/Nova_payment_service.git|dev
Nova_delivery_service|Nova_delivery_service|https://github.com/Fiandriananaprime/Nova_delivery_service.git|dev
Nova_notification_service|Nova_notification_service|https://github.com/Fiandriananaprime/Nova_notification_service.git|dev
nova_admin_service|nova_admin_service|https://github.com/Fiandriananaprime/nova_admin_service.git|dev
Nova_analytics_service|Nova_analytics_service|https://github.com/Fiandriananaprime/Nova_analytics_service.git|dev
Nova-api-gateway|NovaApiGateway|https://github.com/Fiandriananaprime/Nova-api-gateway.git|dev
Nova-Market-Buyer|Nova-Market-Buyer|https://github.com/Fiandriananaprime/Nova-Market-Buyer.git|dev
Nova_Market_Seller|Nova-Market-Seller|https://github.com/Fiandriananaprime/Nova_Market_Seller.git|dev
Nova_Market_admin|Nova-Market-Admin|https://github.com/Fiandriananaprime/Nova_Market_admin.git|dev
novamarket-service-core|novamarket-service-core|https://github.com/Fiandriananaprime/novamarket-service-core.git
nova_grpc|nova_grpc|https://github.com/Fiandriananaprime/nova_grpc.git
Nova_api_type|Nova_api_type|https://github.com/Fiandriananaprime/Nova_api_type.git
MockMobileProvider|MockProvider/mock-mobile-money-service|https://github.com/Fiandriananaprime/MockMobileProvider.git|dev
MockWallet|frontProvider|https://github.com/Fiandriananaprime/MockWallet.git
novamarket-data-export-worker|novamarket-data-export-worker|https://github.com/Fiandriananaprime/Nova_dataExport_Worker.git
EOF
)

while [ "$#" -gt 0 ]; do
  case "$1" in
    -d|--destination) DESTINATION="$2"; shift 2 ;;
    -b|--branch) BRANCH="$2"; shift 2 ;;
    -h|--help) echo "Usage: $0 [-d DESTINATION] [-b BRANCH] [Repository ...]"; exit 0 ;;
    *) SELECTED+=("$1"); shift ;;
  esac
done

mkdir -p "$DESTINATION"
cloned=0; skipped=0; failed=0
while IFS='|' read -r name dir url default_branch; do
  [ -z "$name" ] && continue
  if [ "${#SELECTED[@]}" -gt 0 ]; then
    match=0
    for selector in "${SELECTED[@]}"; do
      if [ "$selector" = "$name" ] || [ "$selector" = "$dir" ]; then match=1; fi
    done
    [ "$match" -eq 1 ] || continue
  fi
  target="$DESTINATION/$dir"
  if [ -e "$target" ]; then
    if git -C "$target" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
      echo "SKIP  $name (already cloned, local state preserved)"
      skipped=$((skipped + 1))
    else
      echo "FAIL  $name (destination exists and is not a Git repository: $target)"
      failed=$((failed + 1))
    fi
    continue
  fi
  mkdir -p "$(dirname "$target")"
  args=(clone)
  clone_branch="${BRANCH:-${default_branch:-}}"
  if [ -n "$clone_branch" ]; then args+=(--branch "$clone_branch"); fi
  if git "${args[@]}" "$url" "$target"; then
    echo "CLONE $name -> $target"
    cloned=$((cloned + 1))
  else
    echo "FAIL  $name (git clone failed; verify repository access and authentication)"
    failed=$((failed + 1))
  fi
done <<< "$CATALOG"

echo "Clone summary: $cloned cloned, $skipped skipped, $failed failed."
[ "$failed" -eq 0 ]
