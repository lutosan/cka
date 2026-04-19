#!/usr/bin/env bash
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/cleanup.sh"
log_step "Removing scenario-10 namespaces"
safe_delete_ns policy-test-src policy-test-dst
log_warn "Calico (if installed) LEFT in place — other scenarios need it"
log_ok "Scenario 10 cleaned"
