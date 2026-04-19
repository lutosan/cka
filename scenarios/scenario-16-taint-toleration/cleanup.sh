#!/usr/bin/env bash
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/cleanup.sh"
log_step "Removing taint and label from all nodes"
untaint_all_nodes environment
for n in $(kubectl get nodes -o name 2>/dev/null); do
    kubectl label "$n" workload- >/dev/null 2>&1 || true
done
log_step "Removing prod-app namespace"
safe_delete_ns prod-app
log_ok "Scenario 16 cleaned"
