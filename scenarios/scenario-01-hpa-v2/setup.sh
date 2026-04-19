#!/usr/bin/env bash
# scenarios/scenario-01-hpa-v2/setup.sh
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/detect-env.sh"
source "$SCRIPT_DIR/../../lib/cleanup.sh"

require_cluster
detect_env
banner "Scenario 01 — HPA v2 with Downscale Stabilization"

NS="autoscale"

# Aggressive cleanup first
log_step "Cleaning any previous scenario-01 state"
safe_delete_ns "$NS"
# Wait for ns to actually go away so create doesn't race
for i in {1..15}; do
    kubectl get ns "$NS" >/dev/null 2>&1 || break
    sleep 2
done

# metrics-server is required — install if missing
if [ "$ENV_METRICS_SERVER" != "yes" ]; then
    log_warn "metrics-server not detected — installing"
    # Apply upstream manifest, then patch for self-signed kubelet certs (common in labs)
    kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml >/dev/null
    # Patch to add --kubelet-insecure-tls (required on most lab clusters)
    kubectl patch deployment metrics-server -n kube-system \
        --type='json' \
        -p='[{"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--kubelet-insecure-tls"}]' >/dev/null 2>&1 || true
    log_step "Waiting for metrics-server to become available (up to 90s)"
    kubectl rollout status deployment metrics-server -n kube-system --timeout=90s >/dev/null 2>&1 || log_warn "metrics-server slow"
else
    log_ok "metrics-server already present"
fi

log_step "Creating namespace $NS"
kubectl create namespace "$NS" >/dev/null

log_step "Creating Deployment apache-server (with CPU requests — required for HPA)"
kubectl apply -n "$NS" -f "$SCRIPT_DIR/manifests/deployment.yaml" >/dev/null

log_step "Waiting for Deployment to roll out"
kubectl rollout status deployment apache-server -n "$NS" --timeout=60s >/dev/null 2>&1 || log_warn "deployment slow"

task_box "
  Create a HorizontalPodAutoscaler in namespace '$NS' that:
    * apiVersion:   autoscaling/v2            (v1 does NOT support behavior!)
    * name:         apache-server
    * scaleTargetRef: Deployment apache-server
    * minReplicas:  1
    * maxReplicas:  4
    * metric:       CPU utilization averaging 50%
    * behavior.scaleDown.stabilizationWindowSeconds: 30

  Success criteria (run ./run.sh verify 01):
    - HPA exists in '$NS' with all fields above
    - metrics-server is reachable (HPA should not show <unknown>/50%)

  Recommended path:
    kubectl autoscale deployment apache-server -n $NS \\
      --cpu-percent=50 --min=1 --max=4 --dry-run=client -o yaml > /tmp/hpa.yaml
    # Edit /tmp/hpa.yaml:
    #   apiVersion -> autoscaling/v2
    #   add spec.behavior.scaleDown.stabilizationWindowSeconds: 30
    kubectl apply -f /tmp/hpa.yaml
"

hint_box "kubectl autoscale alone produces v1 — you MUST edit the YAML to add the behavior block"
trap_box "If the pod has no CPU requests, HPA shows <unknown>/50% — the Deployment in this scenario already has requests set correctly"
echo
log_info "When ready: ./run.sh verify 01"
print_elapsed
