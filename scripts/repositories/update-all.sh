#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
DESTINATION="$(cd "$ROOT/.." && pwd)"
BRANCH=""
SELECTED=()

CATALOG=$(cat <<'EOF'
nova-auth-service|nova_auth_service
Nova_user_service|Nova_user_service
Nova_product_service|Nova_product_service
Nova_store_service|Nova_store_service
Nova_order_service|Nova_order_service
Nova_payment_service|Nova_payment_service
Nova_delivery_service|Nova_delivery_service
Nova_notification_service|Nova_notification_service
nova_admin_service|nova_admin_service
Nova_analytics_service|Nova_analytics_service
Nova-api-gateway|NovaApiGateway
Nova-Market-Buyer|Nova-Market-Buyer
Nova_Market_Seller|Nova-Market-Seller
Nova_Market|Nova-Market-Admin
novamarket-service-core|novamarket-service-core
nova_grpc|nova_grpc
Nova_api_type|Nova_api_type
MockMobileProvider|MockProvider/mock-mobile-money-service
MockWallet|frontProvider
novamarket-data-export-worker|novamarket-data-export-worker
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

updated=0; skipped=0; failed=0
while IFS='|' read -r name dir; do
  [ -z "$name" ] && continue
  if [ "${#SELECTED[@]}" -gt 0 ]; then
    match=0
    for selector in "${SELECTED[@]}"; do
      if [ "$selector" = "$name" ] || [ "$selector" = "$dir" ]; then match=1; fi
    done
    [ "$match" -eq 1 ] || continue
  fi
  target="$DESTINATION/$dir"
  if [ ! -d "$target" ]; then
    echo "FAIL  $name (missing; run clone-all.sh first)"
    failed=$((failed + 1)); continue
  fi
  if ! git -C "$target" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "FAIL  $name (not a Git repository)"
    failed=$((failed + 1)); continue
  fi
  if [ -n "$(git -C "$target" status --porcelain)" ]; then
    echo "SKIP  $name (dirty working tree; local changes preserved)"
    skipped=$((skipped + 1)); continue
  fi
  if ! git -C "$target" fetch --prune origin; then
    echo "FAIL  $name (fetch failed; verify repository access and authentication)"
    failed=$((failed + 1)); continue
  fi
  target_branch="$BRANCH"
  if [ -n "$target_branch" ]; then
    current="$(git -C "$target" branch --show-current)"
    if [ "$current" != "$target_branch" ]; then
      git -C "$target" switch "$target_branch" >/dev/null 2>&1 || git -C "$target" switch --track -c "$target_branch" "origin/$target_branch" >/dev/null 2>&1 || {
        echo "FAIL  $name (branch unavailable: $target_branch)"
        failed=$((failed + 1)); continue
      }
    fi
  else
    upstream="$(git -C "$target" rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null || true)"
    if [ -z "$upstream" ]; then
      echo "FAIL  $name (current branch has no upstream; specify --branch)"
      failed=$((failed + 1)); continue
    fi
    target_branch="${upstream#*/}"
  fi
  if git -C "$target" pull --ff-only origin "$target_branch"; then
    echo "UPDATE $name ($target_branch)"
    updated=$((updated + 1))
  else
    echo "FAIL  $name (fast-forward update failed; inspect manually)"
    failed=$((failed + 1))
  fi
done <<< "$CATALOG"

echo "Update summary: $updated updated, $skipped skipped, $failed failed."
[ "$failed" -eq 0 ]
