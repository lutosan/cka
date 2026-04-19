#!/usr/bin/env bash
set -o pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/assert.sh"
require_cluster
banner "Verify — Scenario 09 — PVC + PV reuse"
NS=mariadb

check_start "PVC 'mariadb-pvc' exists in $NS"
assert_resource_exists pvc mariadb-pvc "$NS"

check_start "PVC is Bound"
ok=false
for i in {1..15}; do
    s=$(kubectl get pvc mariadb-pvc -n "$NS" -o jsonpath='{.status.phase}' 2>/dev/null)
    [ "$s" = "Bound" ] && { ok=true; break; }
    sleep 2
done
if $ok; then check_pass
else check_fail "PVC status=$s"
     log_hint "did you clear claimRef on mariadb-pv first?"
fi

check_start "PVC bound to 'mariadb-pv' (not a newly provisioned PV)"
v=$(kubectl get pvc mariadb-pvc -n "$NS" -o jsonpath='{.spec.volumeName}' 2>/dev/null)
assert_eq "mariadb-pv" "$v"

check_start "PVC uses storageClassName = \"\" (empty string for static binding)"
v=$(kubectl get pvc mariadb-pvc -n "$NS" -o jsonpath='{.spec.storageClassName}' 2>/dev/null)
if [ -z "$v" ] || [ "$v" = '""' ]; then check_pass
else check_fail "storageClassName=$v (expected empty string)"
fi

check_start "PV 'mariadb-pv' status = Bound"
v=$(kubectl get pv mariadb-pv -o jsonpath='{.status.phase}' 2>/dev/null)
assert_eq "Bound" "$v"

check_start "Deployment 'mariadb' exists and references mariadb-pvc"
v=$(kubectl get deploy mariadb -n "$NS" -o jsonpath='{.spec.template.spec.volumes[0].persistentVolumeClaim.claimName}' 2>/dev/null)
assert_eq "mariadb-pvc" "$v"

check_start "MariaDB pod reaches Running (up to 90s)"
ok=false
for i in {1..30}; do
    running=$(kubectl get pods -n "$NS" -l app=mariadb --field-selector=status.phase=Running --no-headers 2>/dev/null | wc -l)
    [ "$running" -ge 1 ] && { ok=true; break; }
    sleep 3
done
if $ok; then check_pass
else check_fail "pod not Running"
     kubectl get pods -n "$NS" | head -3 | sed 's/^/         /'
fi

verify_summary
