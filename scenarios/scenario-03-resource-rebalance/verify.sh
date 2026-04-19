#!/usr/bin/env bash
# scenarios/scenario-03-resource-rebalance/verify.sh
set -o pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/assert.sh"
require_cluster

banner "Verify — Scenario 03 — Resource Rebalance"
NS="wordpress"

check_start "Deployment 'wordpress' exists in $NS"
assert_resource_exists deployment wordpress "$NS"

check_start "Deployment configured for 3 replicas"
v=$(kubectl get deploy wordpress -n "$NS" -o jsonpath='{.spec.replicas}' 2>/dev/null)
assert_eq "3" "$v"

check_start "all 3 pods Running (up to 60s)"
ok=false running=0
for i in {1..20}; do
    running=$(kubectl get pods -n "$NS" -l app=wordpress --field-selector=status.phase=Running --no-headers 2>/dev/null | wc -l)
    if [ "$running" = "3" ]; then ok=true; break; fi
    sleep 3
done
if $ok; then
    check_pass
else
    check_fail "only $running/3 Running"
    kubectl get pods -n "$NS" 2>&1 | head -6 | sed 's/^/         /'
    log_hint "kubectl describe pod -n $NS | grep -A4 Events"
fi

check_start "initContainer and main container have SAME cpu request (task constraint)"
init_cpu=$(kubectl get deploy wordpress -n "$NS" -o jsonpath='{.spec.template.spec.initContainers[0].resources.requests.cpu}' 2>/dev/null)
main_cpu=$(kubectl get deploy wordpress -n "$NS" -o jsonpath='{.spec.template.spec.containers[0].resources.requests.cpu}' 2>/dev/null)
if [ -n "$init_cpu" ] && [ "$init_cpu" = "$main_cpu" ]; then
    check_pass
    log_info "    aligned at $init_cpu"
else
    check_fail "init=$init_cpu  main=$main_cpu — must match"
fi

check_start "initContainer and main container have SAME memory request"
init_m=$(kubectl get deploy wordpress -n "$NS" -o jsonpath='{.spec.template.spec.initContainers[0].resources.requests.memory}' 2>/dev/null)
main_m=$(kubectl get deploy wordpress -n "$NS" -o jsonpath='{.spec.template.spec.containers[0].resources.requests.memory}' 2>/dev/null)
if [ -n "$init_m" ] && [ "$init_m" = "$main_m" ]; then
    check_pass
    log_info "    aligned at $init_m"
else
    check_fail "init=$init_m  main=$main_m — must match"
fi

check_start "main container has limits set (sanity)"
lim=$(kubectl get deploy wordpress -n "$NS" -o jsonpath='{.spec.template.spec.containers[0].resources.limits.cpu}' 2>/dev/null)
assert_not_empty "$lim" "limits.cpu missing"

verify_summary
