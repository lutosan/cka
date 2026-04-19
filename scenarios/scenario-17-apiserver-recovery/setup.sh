#!/usr/bin/env bash
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/detect-env.sh"
source "$SCRIPT_DIR/../../lib/cleanup.sh"
require_root
detect_env
banner "Scenario 17 — kube-apiserver recovery  [DESTRUCTIVE]"

require_static_manifests

MANIFEST=/etc/kubernetes/manifests/kube-apiserver.yaml
BACKUP=/root/kube-apiserver.yaml.ORIGINAL
HINT_FILE=/root/scenario-17-original-etcd-servers.txt

[ ! -f "$MANIFEST" ] && { log_fail "manifest not found at $MANIFEST"; exit 1; }

echo -e "${YELLOW}${BOLD}"
echo "  !!  THIS WILL BREAK THE KUBERNETES API SERVER ON THIS NODE."
echo "  Run ONLY on a throwaway Killercoda cluster."
echo "  Recovery practice — kubectl will stop working until you fix it."
echo -e "${RESET}"
read -r -p "Type 'break it' to proceed: " confirm
[ "$confirm" = "break it" ] || { log_info "aborted"; exit 0; }

log_step "Backing up manifest to $BACKUP"
cp -a "$MANIFEST" "$BACKUP"

log_step "Saving original --etcd-servers value"
original=$(grep -E '^\s*-\s+--etcd-servers=' "$MANIFEST" | head -1 | sed -E 's/^\s*-\s+//')
echo "$original" > "$HINT_FILE"
chmod 600 "$HINT_FILE"
log_info "    original: $original"
log_info "    saved to $HINT_FILE"

log_step "Sabotaging: inserting marker + replacing etcd IP with 192.0.2.99"
# Insert marker comment right before the etcd-servers line
sed -i -E '/--etcd-servers=/i\        # SCENARIO-17-SABOTAGE — do not commit' "$MANIFEST"
# Replace the IP in --etcd-servers with the unreachable test-net address
sed -E -i 's|(--etcd-servers=https?://)[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+(:[0-9]+)|\1192.0.2.99\2|' "$MANIFEST"

log_step "Sabotaged line:"
grep -E -- '--etcd-servers=' "$MANIFEST" | sed 's/^/    /'

log_step "Waiting for apiserver to go down (up to 60s)..."
broken=false
for i in {1..20}; do
    if ! kubectl get nodes >/dev/null 2>&1; then broken=true; break; fi
    sleep 3
done
$broken && log_ok "apiserver is DOWN — kubectl now fails" || log_warn "kubectl still responds — may take more time"

task_box "
  Control plane is broken. kubectl returns connection refused.

  DIAGNOSE (no kubectl allowed):
    crictl ps | grep kube-apiserver
    journalctl -u kubelet -n 50 --no-pager
    cat $MANIFEST | grep etcd

  FIX — choose one path:

  A) SURGICAL EDIT:
     vi $MANIFEST
     # change --etcd-servers back to the correct IP
     # the original value is saved at $HINT_FILE (peek only if stuck)
     # kubelet restarts apiserver automatically within ~30s

  B) RADICAL REGENERATION (silver bullet):
     mv $MANIFEST /tmp/sabotaged.yaml
     kubeadm init phase control-plane apiserver
     # regenerates fresh manifest from the kubeadm-config ConfigMap

  Verify: ./run.sh verify 17   (as root)
"

hint_box "If truly stuck: ./run.sh cleanup 17 restores the backup"
echo
log_info "When ready: ./run.sh verify 17"
print_elapsed
