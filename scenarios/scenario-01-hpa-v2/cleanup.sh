#!/usr/bin/env bash
# scenarios/scenario-01-hpa-v2/cleanup.sh
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/cleanup.sh"

log_step "Removing scenario-01 resources"
safe_delete_ns autoscale
log_info "metrics-server (if installed by setup) is LEFT in place (other scenarios may use it)"
log_ok "Scenario 01 cleaned"
