#!/usr/bin/env bash
# scenarios/scenario-02-argocd-helm/verify.sh
set -o pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/assert.sh"
require_cluster

banner "Verify — Scenario 02 — Argo CD Helm"
NS="argocd"

check_start "namespace '$NS' exists"
assert_resource_exists namespace "$NS"

check_start "NO argoproj.io CRDs installed (THE definitive check)"
crds=$(kubectl get crd -o name 2>/dev/null | grep argoproj.io || true)
if [ -z "$crds" ]; then
    check_pass
else
    check_fail "found argoproj.io CRDs — CRDs were installed"
    echo "$crds" | head -5 | sed 's/^/         /'
    log_hint "for Argo CD chart specifically, use: helm install ... --set crds.install=false"
fi

check_start "argocd-server Deployment exists in $NS"
assert_resource_exists deployment argocd-server "$NS"

check_start "at least 3 argocd pods exist (indicating full install)"
n=$(kubectl get pods -n "$NS" --no-headers 2>/dev/null | wc -l)
assert_numeric_ge "$n" 3

check_start "argocd-server pod reaches Running (up to 90s)"
ok=false
for i in {1..30}; do
    s=$(kubectl get pods -n "$NS" -l app.kubernetes.io/name=argocd-server \
        -o jsonpath='{.items[0].status.phase}' 2>/dev/null || echo "")
    if [ "$s" = "Running" ]; then ok=true; break; fi
    sleep 3
done
if $ok; then
    check_pass
else
    check_fail "argocd-server did not reach Running"
    kubectl get pods -n "$NS" 2>&1 | head -8 | sed 's/^/         /'
fi

verify_summary
