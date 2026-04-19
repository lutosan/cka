#!/usr/bin/env bash
set -o pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/detect-env.sh"
source "$SCRIPT_DIR/../../lib/assert.sh"
require_cluster
detect_env
banner "Verify — Scenario 10 — CNI enforcement"

check_start "NetworkPolicy 'default-deny-ingress' exists in policy-test-dst"
assert_resource_exists networkpolicy default-deny-ingress policy-test-dst

check_start "a policy-enforcing CNI is installed (calico/cilium/weave)"
if [ "$ENV_ENFORCES_POLICY" = "yes" ]; then
    check_pass
    log_info "    CNI: $ENV_CNI"
else
    check_fail "no policy-enforcing CNI detected (found: $ENV_CNI)"
    log_hint "kubectl apply -f https://raw.githubusercontent.com/projectcalico/calico/v3.27.0/manifests/calico.yaml"
fi

check_start "all nodes are Ready"
nr=$(kubectl get nodes --no-headers 2>/dev/null | awk '$2!="Ready"' | wc -l)
assert_eq "0" "$nr"

check_start "LIVE: attacker in policy-test-src is BLOCKED from target.policy-test-dst.svc"
assert_endpoint_blocked policy-test-src attacker http://target.policy-test-dst.svc.cluster.local

verify_summary
