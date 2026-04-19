#!/usr/bin/env bash
set -o pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/assert.sh"
require_cluster
banner "Verify — Scenario 12 — Sidecar logging"
NS=app-logs

check_start "Deployment 'app' exists in $NS"
assert_resource_exists deployment app "$NS"

check_start "Deployment has exactly 2 containers"
n=$(kubectl get deploy app -n $NS -o jsonpath='{.spec.template.spec.containers[*].name}' 2>/dev/null | wc -w)
assert_eq "2" "$n"

check_start "emptyDir volume exists at pod level"
v=$(kubectl get deploy app -n $NS -o jsonpath='{.spec.template.spec.volumes[0].emptyDir}' 2>/dev/null)
assert_not_empty "$v" "no emptyDir found in volumes[]"

check_start "volume is named (any name is fine)"
vn=$(kubectl get deploy app -n $NS -o jsonpath='{.spec.template.spec.volumes[0].name}' 2>/dev/null)
assert_not_empty "$vn"

check_start "both containers mount same path"
mp1=$(kubectl get deploy app -n $NS -o jsonpath='{.spec.template.spec.containers[0].volumeMounts[0].mountPath}' 2>/dev/null)
mp2=$(kubectl get deploy app -n $NS -o jsonpath='{.spec.template.spec.containers[1].volumeMounts[0].mountPath}' 2>/dev/null)
if [ -n "$mp1" ] && [ "$mp1" = "$mp2" ]; then check_pass; log_info "    mountPath: $mp1"
else check_fail "c0=$mp1  c1=$mp2 — must match"
fi

check_start "sidecar container uses tail -F (capital F)"
# Find which container has the tail command; accept either args or command to carry it
cmds=$(kubectl get deploy app -n $NS -o jsonpath='{range .spec.template.spec.containers[*]}{.command}{" "}{.args}{"\n"}{end}' 2>/dev/null)
if echo "$cmds" | grep -q 'tail[[:space:]]*-F'; then check_pass
elif echo "$cmds" | grep -q 'tail[[:space:]]*-f'; then
    check_fail "found 'tail -f' (lowercase) — crashes if file missing. Use 'tail -F'"
else
    check_fail "no 'tail -F' found in any container"
fi

check_start "pod is 2/2 Ready (up to 60s)"
ok=false
for i in {1..20}; do
    ready=$(kubectl get pods -n $NS -l app=app -o jsonpath='{.items[0].status.containerStatuses[*].ready}' 2>/dev/null)
    if [ "$ready" = "true true" ]; then ok=true; break; fi
    sleep 3
done
if $ok; then check_pass
else check_fail "pod not 2/2 Ready"
     kubectl get pods -n $NS | head -3 | sed 's/^/         /'
fi

check_start "sidecar logs show app entries"
sleep 3
pod=$(kubectl get pod -n $NS -l app=app -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)
# find sidecar = the container that is NOT the app
sidecar=$(kubectl get deploy app -n $NS -o jsonpath='{.spec.template.spec.containers[?(@.name!="app")].name}' 2>/dev/null | awk '{print $1}')
if [ -n "$pod" ] && [ -n "$sidecar" ]; then
    logs=$(kubectl logs -n $NS "$pod" -c "$sidecar" --tail=5 2>/dev/null || true)
    if echo "$logs" | grep -q 'app entry'; then check_pass
    else check_fail "sidecar produced no visible logs yet"
         log_hint "wait 10s — app writes every 3s"
    fi
else
    check_fail "could not determine sidecar container name"
fi

verify_summary
