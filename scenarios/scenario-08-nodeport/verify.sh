#!/usr/bin/env bash
set -o pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/assert.sh"
require_cluster
banner "Verify — Scenario 08 — NodePort"
NS=relative

check_start "Service 'notepad' exists in $NS"
assert_resource_exists service notepad "$NS"

check_start "Service type = NodePort"
assert_jsonpath service notepad "$NS" '{.spec.type}' NodePort

check_start "Service port = 80"
assert_jsonpath service notepad "$NS" '{.spec.ports[0].port}' 80

check_start "targetPort = 80"
v=$(kubectl get svc notepad -n "$NS" -o jsonpath='{.spec.ports[0].targetPort}' 2>/dev/null)
assert_eq "80" "$v"

check_start "nodePort in range 30000-32767"
np=$(kubectl get svc notepad -n "$NS" -o jsonpath='{.spec.ports[0].nodePort}' 2>/dev/null)
if [ -n "$np" ] && [ "$np" -ge 30000 ] && [ "$np" -le 32767 ]; then check_pass
else check_fail "nodePort=$np out of range"
fi

check_start "Endpoints populated (THE real proof)"
eps=$(kubectl get endpoints notepad -n "$NS" -o jsonpath='{.subsets[*].addresses[*].ip}' 2>/dev/null)
if [ -n "$eps" ]; then
    check_pass
    log_info "    endpoints: $eps"
else
    check_fail "Endpoints empty — selector does not match pod labels"
    log_hint "kubectl get pods -n $NS --show-labels → compare with kubectl describe svc notepad -n $NS"
fi

verify_summary
