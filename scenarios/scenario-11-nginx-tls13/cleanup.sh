#!/usr/bin/env bash
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
NS=ingress-nginx
CM=$(kubectl get cm -n $NS -o name 2>/dev/null | grep -E 'ingress-nginx-controller|nginx-config' | head -1)
[ -n "$CM" ] && kubectl patch $CM -n $NS --type=json -p='[{"op":"remove","path":"/data/ssl-protocols"}]' >/dev/null 2>&1 || true
log_warn "ingress-nginx LEFT installed (used by scenario 13 too)"
log_ok "Scenario 11 cleaned"
