#!/usr/bin/env bash
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
require_cluster
banner "Scenario 07 — CRD Discovery + kubectl explain"

log_step "Removing stale output files"
rm -f /root/resources.yaml /root/subject.yaml 2>/dev/null || true
if [ -n "${SUDO_USER:-}" ] && [ -d "/home/$SUDO_USER" ]; then
    rm -f "/home/$SUDO_USER/resources.yaml" "/home/$SUDO_USER/subject.yaml" 2>/dev/null || true
fi

log_step "Ensuring cert-manager.io CRDs exist on the cluster (installs if missing)"
if ! kubectl get crd certificates.cert-manager.io >/dev/null 2>&1; then
    log_info "installing cert-manager CRDs only (not the full operator)"
    kubectl apply -f https://github.com/cert-manager/cert-manager/releases/download/v1.14.4/cert-manager.crds.yaml >/dev/null 2>&1 || {
        log_fail "failed to install cert-manager CRDs — no internet?"
        exit 1
    }
    sleep 3
else
    log_ok "cert-manager CRDs already present"
fi

log_step "Confirming CRDs are queryable"
kubectl get crd | grep cert-manager.io | head -5

task_box "
  Two tasks:

  TASK A — Save the list of all cert-manager.io CRDs to /root/resources.yaml
    kubectl get crd | grep cert-manager.io > /root/resources.yaml

  TASK B — Use kubectl explain to view the Certificate.spec.subject field
    (dot notation — navigate the schema), and save the output to /root/subject.yaml
    kubectl explain certificate.spec.subject > /root/subject.yaml

  Verify will check both files exist and contain meaningful content.
"

hint_box "kubectl explain <kind>.spec.<field>  — dot notation, case-sensitive"
hint_box "--recursive on kubectl explain shows the full schema"
echo
log_info "When ready: ./run.sh verify 07"
print_elapsed
