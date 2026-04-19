#!/usr/bin/env bash
# scenarios/scenario-01-hpa-v2/verify.sh
set -o pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/assert.sh"
require_cluster

banner "Verify — Scenario 01 — HPA v2"
NS="autoscale"

check_start "HPA 'apache-server' exists in namespace $NS"
assert_resource_exists hpa apache-server "$NS"

check_start "apiVersion is autoscaling/v2"
v=$(kubectl get hpa apache-server -n "$NS" -o jsonpath='{.apiVersion}' 2>/dev/null)
assert_eq "autoscaling/v2" "$v"

check_start "scaleTargetRef.name = apache-server"
v=$(kubectl get hpa apache-server -n "$NS" -o jsonpath='{.spec.scaleTargetRef.name}' 2>/dev/null)
assert_eq "apache-server" "$v"

check_start "scaleTargetRef.kind = Deployment"
v=$(kubectl get hpa apache-server -n "$NS" -o jsonpath='{.spec.scaleTargetRef.kind}' 2>/dev/null)
assert_eq "Deployment" "$v"

check_start "minReplicas = 1"
v=$(kubectl get hpa apache-server -n "$NS" -o jsonpath='{.spec.minReplicas}' 2>/dev/null)
assert_eq "1" "$v"

check_start "maxReplicas = 4"
v=$(kubectl get hpa apache-server -n "$NS" -o jsonpath='{.spec.maxReplicas}' 2>/dev/null)
assert_eq "4" "$v"

check_start "metric is Resource + cpu"
v_type=$(kubectl get hpa apache-server -n "$NS" -o jsonpath='{.spec.metrics[0].type}' 2>/dev/null)
v_res=$(kubectl get hpa apache-server -n "$NS" -o jsonpath='{.spec.metrics[0].resource.name}' 2>/dev/null)
if [ "$v_type" = "Resource" ] && [ "$v_res" = "cpu" ]; then
    check_pass
else
    check_fail "got type=$v_type resource=$v_res  (expected Resource/cpu)"
fi

check_start "averageUtilization = 50"
v=$(kubectl get hpa apache-server -n "$NS" -o jsonpath='{.spec.metrics[0].resource.target.averageUtilization}' 2>/dev/null)
assert_eq "50" "$v"

check_start "behavior.scaleDown.stabilizationWindowSeconds = 30"
v=$(kubectl get hpa apache-server -n "$NS" -o jsonpath='{.spec.behavior.scaleDown.stabilizationWindowSeconds}' 2>/dev/null)
if [ "$v" = "30" ]; then
    check_pass
else
    check_fail "got='$v'  (common mistake: still using autoscaling/v1 which ignores behavior)"
    log_hint "kubectl get hpa apache-server -n $NS -o yaml | head -20"
fi

check_start "HPA is reading metrics (not <unknown>)"
# Give HPA up to 45s to populate — metrics-server needs time on fresh installs
ok=false
for i in {1..15}; do
    targets=$(kubectl get hpa apache-server -n "$NS" -o jsonpath='{.status.currentMetrics[0].resource.current.averageUtilization}' 2>/dev/null || echo "")
    if [ -n "$targets" ]; then ok=true; break; fi
    sleep 3
done
if $ok; then
    check_pass
    log_info "    current utilization: ${targets}%"
else
    check_fail "HPA status has no currentMetrics — metrics-server may still be starting"
    log_hint "wait 30s and verify again — metrics-server takes time on first boot"
fi

verify_summary
