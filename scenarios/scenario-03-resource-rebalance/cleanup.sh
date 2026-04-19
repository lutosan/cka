#!/usr/bin/env bash
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/cleanup.sh"
log_step "Removing scenario-03 resources"
safe_delete_ns wordpress
rm -f /tmp/s03-deploy.yaml
log_ok "Scenario 03 cleaned"
