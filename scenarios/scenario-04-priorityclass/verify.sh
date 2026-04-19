#!/usr/bin/env bash
set -o pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/assert.sh"
require_cluster
banner "Verify — Scenario 04 — PriorityClass"

check_start "PriorityClass 'high-priority-user-workload' exists"
assert_resource_exists priorityclass high-priority-user-workload

check_start "value = 999999 (exactly critical - 1)"
v=$(kubectl get pc high-priority-user-workload -o jsonpath='{.value}' 2>/dev/null)
assert_eq "999999" "$v"

check_start "globalDefault = false"
v=$(kubectl get pc high-priority-user-workload -o jsonpath='{.globalDefault}' 2>/dev/null)
# empty means default (false)
[ -z "$v" ] && v="false"
assert_eq "false" "$v"

check_start "Deployment busybox-logger uses priorityClassName"
v=$(kubectl get deploy busybox-logger -n priority -o jsonpath='{.spec.template.spec.priorityClassName}' 2>/dev/null)
assert_eq "high-priority-user-workload" "$v"

check_start "pod shows Priority: 999999 in its spec"
pod=$(kubectl get pods -n priority -l app=busybox-logger -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)
if [ -n "$pod" ]; then
    p=$(kubectl get pod "$pod" -n priority -o jsonpath='{.spec.priority}' 2>/dev/null)
    assert_eq "999999" "$p"
else
    check_fail "no busybox-logger pod found"
fi

check_start "critical-user-workload was NOT modified (value still 1000000)"
v=$(kubectl get pc critical-user-workload -o jsonpath='{.value}' 2>/dev/null)
assert_eq "1000000" "$v"

verify_summary
