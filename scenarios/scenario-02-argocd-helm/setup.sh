#!/usr/bin/env bash
# scenarios/scenario-02-argocd-helm/setup.sh
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/detect-env.sh"
source "$SCRIPT_DIR/../../lib/cleanup.sh"

require_cluster
banner "Scenario 02 — Argo CD Helm Install Without CRDs"

log_step "Aggressive cleanup of previous runs"
remove_helm_release argocd argocd
safe_delete_ns argocd
safe_delete_argoproj_crds
# Wait for ns gone
for i in {1..15}; do kubectl get ns argocd >/dev/null 2>&1 || break; sleep 2; done

require_helm || { log_fail "helm is required for this scenario"; exit 1; }

log_step "Adding argo Helm repo"
helm repo add argo https://argoproj.github.io/argo-helm >/dev/null 2>&1 || true
if ! helm repo update >/dev/null 2>&1; then
    log_warn "helm repo update failed — possibly no internet. Scenario may not work."
fi

log_step "Confirming chart version 7.7.3 is available"
if helm search repo argo/argo-cd --versions 2>/dev/null | grep -q '^argo/argo-cd\s\+7\.7\.3'; then
    log_ok "chart version 7.7.3 available"
else
    log_warn "chart version 7.7.3 not found in index — continuing anyway (may fail at install time)"
fi

task_box "
  Install Argo CD using Helm with these constraints:

    * Chart:      argo/argo-cd
    * Version:    7.7.3
    * Release:    argocd
    * Namespace:  argocd   (create it first)
    * CRDs:       MUST NOT be installed

  TWO valid approaches:

  Approach A — offline render + apply:
    kubectl create namespace argocd
    helm template argocd argo/argo-cd \\
      --version 7.7.3 --namespace argocd --skip-crds \\
      | kubectl apply -n argocd -f -

  Approach B — standard install with CRD opt-out (canonical for this chart):
    kubectl create namespace argocd
    helm install argocd argo/argo-cd \\
      --version 7.7.3 --namespace argocd \\
      --set crds.install=false

  Verify criteria:
    - namespace 'argocd' exists
    - NO argoproj.io CRDs installed (kubectl get crd | grep argoproj.io → empty)
    - argocd-server Deployment exists
    - argocd-server pod reaches Running
"

hint_box "Argo CD moved CRDs from /crds to /templates in chart 5.2.0+. For this chart, --set crds.install=false is the canonical opt-out."
trap_box "Forgetting --namespace on helm template lands resources in 'default'"
echo
log_info "When ready: ./run.sh verify 02"
print_elapsed
