#!/usr/bin/env bash
set -o pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/assert.sh"
require_cluster
banner "Verify — Scenario 13 — Ingress"
NS=echoserver

check_start "Ingress 'echo-ingress' exists in $NS"
assert_resource_exists ingress echo-ingress "$NS"

check_start "ingressClassName is set"
v=$(kubectl get ingress echo-ingress -n $NS -o jsonpath='{.spec.ingressClassName}' 2>/dev/null)
assert_not_empty "$v"

check_start "host = example.org"
assert_jsonpath ingress echo-ingress "$NS" '{.spec.rules[0].host}' example.org

check_start "path = /echo"
assert_jsonpath ingress echo-ingress "$NS" '{.spec.rules[0].http.paths[0].path}' "/echo"

check_start "pathType = Prefix"
assert_jsonpath ingress echo-ingress "$NS" '{.spec.rules[0].http.paths[0].pathType}' Prefix

check_start "backend service = echoserver-service"
assert_jsonpath ingress echo-ingress "$NS" '{.spec.rules[0].http.paths[0].backend.service.name}' echoserver-service

check_start "backend port = 8080"
assert_jsonpath ingress echo-ingress "$NS" '{.spec.rules[0].http.paths[0].backend.service.port.number}' 8080

check_start "Ingress ADDRESS populated (up to 30s)"
ok=false
for i in {1..15}; do
    a=$(kubectl get ingress echo-ingress -n $NS -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null)
    [ -z "$a" ] && a=$(kubectl get ingress echo-ingress -n $NS -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null)
    [ -n "$a" ] && { ok=true; break; }
    sleep 2
done
if $ok; then check_pass; log_info "    ADDRESS: $a"
else check_fail "ADDRESS empty — controller hasn't picked it up"
fi

verify_summary
