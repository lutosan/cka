#!/usr/bin/env bash
set -o pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/assert.sh"
require_root
banner "Verify — Scenario 17 — apiserver recovery"

MANIFEST=/etc/kubernetes/manifests/kube-apiserver.yaml

check_start "manifest exists at $MANIFEST"
if [ -f "$MANIFEST" ]; then check_pass
else
    check_fail "manifest missing"
    log_hint "if you moved it: kubeadm init phase control-plane apiserver"
    verify_summary; exit 1
fi

check_start "sabotage IP 192.0.2.99 is GONE"
if grep -q '192.0.2.99' "$MANIFEST"; then
    check_fail "sabotage IP still in manifest"
else check_pass
fi

check_start "a valid --etcd-servers flag is present"
etcd_line=$(grep -E '^\s*-\s+--etcd-servers=' "$MANIFEST" | head -1 || true)
if [ -n "$etcd_line" ]; then
    check_pass
    log_info "    $etcd_line"
else
    check_fail "no --etcd-servers flag in manifest"
fi

check_start "apiserver container is Running (crictl)"
if command -v crictl >/dev/null 2>&1; then
    ok=false
    for i in {1..20}; do
        if crictl ps 2>/dev/null | grep -q kube-apiserver; then ok=true; break; fi
        sleep 3
    done
    $ok && check_pass || check_fail "apiserver container not Running"
else
    log_warn "crictl not available — skipping container check"
fi

check_start "kubectl get nodes succeeds"
ok=false
for i in {1..15}; do
    if kubectl get nodes >/dev/null 2>&1; then ok=true; break; fi
    sleep 3
done
if $ok; then check_pass
    kubectl get nodes 2>/dev/null | sed 's/^/    /'
else
    check_fail "kubectl still cannot reach apiserver"
fi

check_start "full cluster readable (kube-system pods)"
if kubectl get pods -n kube-system >/dev/null 2>&1; then check_pass
else check_fail "cannot list kube-system"
fi

verify_summary
