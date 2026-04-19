#!/usr/bin/env bash
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/cleanup.sh"
log_step "Removing scenario-08 namespace"
safe_delete_ns relative
log_ok "Scenario 08 cleaned"
