#!/usr/bin/env bash
# scenarios/scenario-03-resource-rebalance/setup.sh
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/detect-env.sh"
source "$SCRIPT_DIR/../../lib/cleanup.sh"

require_cluster
detect_env
banner "Scenario 03 — Resource Rebalance / Pending Pod"

NS="wordpress"

log_step "Aggressive cleanup of previous runs"
safe_delete_ns "$NS"
for i in {1..15}; do kubectl get ns "$NS" >/dev/null 2>&1 || break; sleep 2; done

# Determine oversize request: 90% of the smallest node's allocatable CPU
base_m="${ENV_NODE_CPU_M_MIN:-2000}"
over_req=$(( base_m * 90 / 100 ))
# Clamp to reasonable range so the scenario always reproduces
if [ "$over_req" -lt 800 ]; then over_req=800; fi
if [ "$over_req" -gt 1800 ]; then over_req=1800; fi

log_info "smallest node allocatable CPU: ${base_m}m"
log_info "oversized request used:        ${over_req}m  (3 replicas = $((over_req*3))m needed)"

if [ "${base_m}" -ge "4000" ]; then
    log_warn "this looks like a big node — even oversized request may still fit 3 replicas."
    log_warn "Killercoda gives more realistic pressure. Continuing anyway."
fi

log_step "Creating namespace $NS"
kubectl create namespace "$NS" >/dev/null

log_step "Rendering deployment manifest with request=${over_req}m"
sed "s|__OVERREQ__|${over_req}m|g" "$SCRIPT_DIR/manifests/deployment.yaml.tpl" > /tmp/s03-deploy.yaml

log_step "Applying broken Deployment (intentional oversized requests)"
kubectl apply -n "$NS" -f /tmp/s03-deploy.yaml >/dev/null

log_step "Giving scheduler 10s to place what it can"
sleep 10
kubectl get pods -n "$NS" -o wide

task_box "
  Deployment 'wordpress' in namespace '$NS' has 3 replicas but not all Running.

  Your tasks:
    1. kubectl describe pod <pending-pod> → confirm 'Insufficient cpu' in Events
    2. kubectl describe node <node> → read Allocatable and Allocated resources
    3. Scale to 0:    kubectl scale deploy wordpress -n $NS --replicas=0
    4. kubectl edit deploy wordpress -n $NS
         - reduce requests.cpu and requests.memory on BOTH initContainer AND main container
         - keep them ALIGNED (same value on init and main) — task constraint
    5. Scale back:    kubectl scale deploy wordpress -n $NS --replicas=3
    6. All 3 pods Running

  Verify will check:
    - 3/3 Running
    - initContainer and main container have SAME requests.cpu
    - initContainer and main container have SAME requests.memory

  Remember:
    - Only REQUESTS affect scheduling. Limits don't.
    - Init containers are max() across them; regular are sum(). In this scenario both
      are aligned so effective request = single container's request.
"

hint_box "kubectl describe pod -n $NS  — look in the Events section for 'Insufficient cpu'"
trap_box "Reducing limits only does nothing — the scheduler never looks at limits"
echo
log_info "When ready: ./run.sh verify 03"
print_elapsed
