#!/usr/bin/env bash
set -o pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/assert.sh"
require_cluster
banner "Verify — Scenario 14 — Gateway API"
NS=gateway-migrate

check_start "Gateway API CRDs installed"
if kubectl get crd gateways.gateway.networking.k8s.io >/dev/null 2>&1 && \
   kubectl get crd httproutes.gateway.networking.k8s.io >/dev/null 2>&1; then check_pass
else check_fail "CRDs missing"; verify_summary; exit 1
fi

check_start "Gateway 'web-gateway' exists in $NS"
assert_resource_exists gateway web-gateway "$NS"

check_start "Gateway.spec.gatewayClassName set"
v=$(kubectl get gateway web-gateway -n $NS -o jsonpath='{.spec.gatewayClassName}' 2>/dev/null)
assert_not_empty "$v"

check_start "Gateway listener[0].port = 80"
assert_jsonpath gateway web-gateway "$NS" '{.spec.listeners[0].port}' 80

check_start "Gateway listener[0].protocol = HTTP"
assert_jsonpath gateway web-gateway "$NS" '{.spec.listeners[0].protocol}' HTTP

check_start "HTTPRoute 'web-route' exists"
assert_resource_exists httproute web-route "$NS"

check_start "HTTPRoute parentRefs → web-gateway"
assert_jsonpath httproute web-route "$NS" '{.spec.parentRefs[0].name}' web-gateway

check_start "HTTPRoute hostnames includes example.com"
assert_jsonpath httproute web-route "$NS" '{.spec.hostnames[0]}' example.com

check_start "HTTPRoute path.value = /"
assert_jsonpath httproute web-route "$NS" '{.spec.rules[0].matches[0].path.value}' "/"

check_start "HTTPRoute path.type = PathPrefix"
assert_jsonpath httproute web-route "$NS" '{.spec.rules[0].matches[0].path.type}' PathPrefix

check_start "HTTPRoute backendRefs[0].name = web-service"
assert_jsonpath httproute web-route "$NS" '{.spec.rules[0].backendRefs[0].name}' web-service

check_start "HTTPRoute backendRefs[0].port = 80"
assert_jsonpath httproute web-route "$NS" '{.spec.rules[0].backendRefs[0].port}' 80

verify_summary
