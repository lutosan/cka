#!/usr/bin/env bash
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/cleanup.sh"
log_step "Removing scenario-04 resources"
kubectl delete priorityclass high-priority-user-workload critical-user-workload --ignore-not-found=true >/dev/null 2>&1 || true
safe_delete_ns priority
log_ok "Scenario 04 cleaned"
