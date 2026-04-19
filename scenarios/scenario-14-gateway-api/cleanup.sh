#!/usr/bin/env bash
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/cleanup.sh"
safe_delete_ns gateway-migrate
log_warn "Gateway API CRDs and placeholder GatewayClass LEFT in place"
log_ok "Scenario 14 cleaned"
