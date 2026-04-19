#!/usr/bin/env bash
set -o pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/assert.sh"
require_cluster
banner "Verify — Scenario 07 — CRD Discovery"

find_file() {
    local name="$1"
    [ -f "/root/$name" ] && { echo "/root/$name"; return; }
    [ -n "${SUDO_USER:-}" ] && [ -f "/home/$SUDO_USER/$name" ] && { echo "/home/$SUDO_USER/$name"; return; }
    # fallback: current dir
    [ -f "./$name" ] && { echo "./$name"; return; }
    echo ""
}

check_start "file 'resources.yaml' exists (in /root/ or \$HOME)"
R=$(find_file resources.yaml)
if [ -n "$R" ]; then check_pass; log_info "    found: $R"
else check_fail "not found in /root/ or \$HOME"
fi

check_start "resources.yaml contains cert-manager.io CRD references"
if [ -n "$R" ] && grep -q 'cert-manager.io' "$R"; then
    check_pass
    log_info "    $(wc -l < "$R") lines"
else
    check_fail "file missing or doesn't mention cert-manager.io"
    log_hint "kubectl get crd | grep cert-manager.io > /root/resources.yaml"
fi

check_start "file 'subject.yaml' exists"
S=$(find_file subject.yaml)
if [ -n "$S" ]; then check_pass; log_info "    found: $S"
else check_fail "not found"
fi

check_start "subject.yaml has kubectl explain output (FIELDS/DESCRIPTION)"
if [ -n "$S" ] && grep -qE 'FIELDS|DESCRIPTION|KIND' "$S"; then
    check_pass
else
    check_fail "doesn't look like kubectl explain output"
    log_hint "kubectl explain certificate.spec.subject > /root/subject.yaml"
fi

verify_summary
