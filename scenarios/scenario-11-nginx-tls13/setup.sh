#!/usr/bin/env bash
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/detect-env.sh"
require_cluster
detect_env
banner "Scenario 11 — NGINX TLS 1.3"

NS=ingress-nginx

if [ "$ENV_INGRESS_NGINX" != "yes" ]; then
    log_warn "ingress-nginx not present — installing baremetal controller"
    kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.10.0/deploy/static/provider/baremetal/deploy.yaml >/dev/null
    kubectl wait --namespace $NS --for=condition=available --timeout=120s deployment/ingress-nginx-controller >/dev/null 2>&1 || log_warn "slow"
fi

CM=$(kubectl get cm -n $NS -o name 2>/dev/null | grep -E 'ingress-nginx-controller|nginx-config' | head -1)
[ -z "$CM" ] && { log_fail "no NGINX ConfigMap found"; exit 1; }
CM_NAME=${CM#configmap/}

log_step "Removing ssl-protocols key (clean starting state)"
kubectl patch $CM -n $NS --type=json -p='[{"op":"remove","path":"/data/ssl-protocols"}]' >/dev/null 2>&1 || true

task_box "
  Configure NGINX to accept ONLY TLS 1.3 via its ConfigMap.

  ConfigMap: $CM_NAME
  Namespace: $NS

  Set data.ssl-protocols = \"TLSv1.3\"  (HYPHEN in key, lowercase v in value)

  One-line patch:
    kubectl patch cm $CM_NAME -n $NS --type merge -p '{\"data\":{\"ssl-protocols\":\"TLSv1.3\"}}'
"
trap_box "ssl_protocols (underscore) = WRONG. Key must be ssl-protocols."
echo
log_info "When ready: ./run.sh verify 11"
print_elapsed
