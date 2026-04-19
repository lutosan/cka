#!/usr/bin/env bash
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/cleanup.sh"
require_root
banner "Scenario 17 cleanup — restoring apiserver"

MANIFEST=/etc/kubernetes/manifests/kube-apiserver.yaml
BACKUP=/root/kube-apiserver.yaml.ORIGINAL
HINT_FILE=/root/scenario-17-original-etcd-servers.txt

if restore_manifest_backup "$MANIFEST" "$BACKUP"; then
    :
else
    log_warn "no backup — trying kubeadm regeneration"
    if [ ! -f "$MANIFEST" ] || grep -q '192.0.2.99' "$MANIFEST" 2>/dev/null; then
        rm -f "$MANIFEST"
        kubeadm init phase control-plane apiserver || log_warn "kubeadm regen failed"
    fi
fi

log_step "Waiting for apiserver (up to 90s)"
ok=false
for i in {1..30}; do
    if kubectl get nodes >/dev/null 2>&1; then ok=true; break; fi
    sleep 3
done
$ok && log_ok "apiserver is back" || log_warn "apiserver still down — check journalctl -u kubelet"

rm -f "$BACKUP" "$HINT_FILE"
log_ok "Scenario 17 cleaned"
