#!/usr/bin/env bash
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
log_step "Removing scenario-07 output files"
rm -f /root/resources.yaml /root/subject.yaml 2>/dev/null || true
[ -n "${SUDO_USER:-}" ] && rm -f "/home/$SUDO_USER/resources.yaml" "/home/$SUDO_USER/subject.yaml" 2>/dev/null || true
log_warn "cert-manager CRDs LEFT in place (harmless, and scenario 07 depends on them)"
log_ok "Scenario 07 cleaned"
