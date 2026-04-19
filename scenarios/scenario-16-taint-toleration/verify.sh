#!/usr/bin/env bash
set -o pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/assert.sh"
require_cluster
banner "Verify — Scenario 16 — Taint + Toleration"
NS=prod-app

check_start "Deployment 'prod-worker' exists in $NS"
assert_resource_exists deployment prod-worker "$NS"

check_start "Deployment has a matching toleration (environment / NoSchedule)"
toleration_keys=$(kubectl get deploy prod-worker -n $NS -o jsonpath='{range .spec.template.spec.tolerations[*]}{.key}={.value}:{.effect}{"\n"}{end}' 2>/dev/null)
if echo "$toleration_keys" | grep -qE '^environment(=prod)?:NoSchedule'; then
    check_pass
    log_info "    tolerations found:"
    echo "$toleration_keys" | sed 's/^/       /'
else
    check_fail "no toleration matching key=environment effect=NoSchedule"
fi

check_start "pods are Running (up to 60s)"
ok=false
for i in {1..20}; do
    running=$(kubectl get pods -n $NS -l app=prod-worker --field-selector=status.phase=Running --no-headers 2>/dev/null | wc -l)
    if [ "$running" -ge 1 ]; then ok=true; break; fi
    sleep 3
done
if $ok; then check_pass
else check_fail "pods still not Running"
     kubectl get pods -n $NS | head -4 | sed 's/^/         /'
fi

check_start "pod scheduled onto a node with the environment=prod taint"
pod=$(kubectl get pods -n $NS -l app=prod-worker -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)
node=$(kubectl get pod "$pod" -n $NS -o jsonpath='{.spec.nodeName}' 2>/dev/null)
if [ -n "$node" ]; then
    t=$(kubectl get node "$node" -o jsonpath='{range .spec.taints[?(@.key=="environment")]}{.key}={.value}:{.effect}{"\n"}{end}' 2>/dev/null)
    if echo "$t" | grep -q "environment=prod:NoSchedule"; then
        check_pass; log_info "    running on $node"
    else
        check_fail "pod on $node but node is NOT tainted — check setup"
    fi
else
    check_fail "could not find pod's nodeName"
fi

verify_summary
