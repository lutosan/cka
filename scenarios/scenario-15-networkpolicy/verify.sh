#!/usr/bin/env bash
set -o pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/detect-env.sh"
source "$SCRIPT_DIR/../../lib/assert.sh"
require_cluster
detect_env
banner "Verify — Scenario 15 — NetworkPolicy"

if [ "$ENV_ENFORCES_POLICY" != "yes" ]; then
    log_warn "CNI ($ENV_CNI) does NOT enforce NetworkPolicy — live tests will incorrectly 'pass'"
    log_warn "Use Killercoda with Calico to validate for real"
fi

check_start "frontend namespace labeled (name=frontend)"
v=$(kubectl get namespace frontend -o jsonpath='{.metadata.labels.name}' 2>/dev/null)
assert_eq "frontend" "$v"

check_start "backend namespace labeled (name=backend)"
v=$(kubectl get namespace backend -o jsonpath='{.metadata.labels.name}' 2>/dev/null)
assert_eq "backend" "$v"

check_start "at least one NetworkPolicy in backend namespace"
n=$(kubectl get networkpolicy -n backend --no-headers 2>/dev/null | wc -l)
assert_numeric_ge "$n" 1

check_start "ALLOWED: frontend/frontend-app → backend"
assert_endpoint_ok frontend frontend-app http://backend.backend.svc.cluster.local

check_start "BLOCKED: frontend/frontend-noisy (wrong label) → backend"
assert_endpoint_blocked frontend frontend-noisy http://backend.backend.svc.cluster.local

check_start "BLOCKED: other/attacker (wrong ns) → backend"
assert_endpoint_blocked other attacker http://backend.backend.svc.cluster.local

verify_summary
