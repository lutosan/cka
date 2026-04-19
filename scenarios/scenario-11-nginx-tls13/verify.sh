#!/usr/bin/env bash
set -o pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/assert.sh"
require_cluster
banner "Verify — Scenario 11 — NGINX TLS 1.3"
NS=ingress-nginx

check_start "NGINX ingress ConfigMap exists"
CM=$(kubectl get cm -n $NS -o name 2>/dev/null | grep -E 'ingress-nginx-controller|nginx-config' | head -1)
[ -n "$CM" ] && check_pass || { check_fail "no CM found"; verify_summary; exit 1; }
CM_NAME=${CM#configmap/}

check_start "data.ssl-protocols is set (HYPHEN key, not underscore)"
v=$(kubectl get $CM -n $NS -o jsonpath='{.data.ssl-protocols}' 2>/dev/null)
if [ -n "$v" ]; then check_pass; log_info "    value: '$v'"
else
    check_fail "ssl-protocols not set"
    w=$(kubectl get $CM -n $NS -o jsonpath='{.data.ssl_protocols}' 2>/dev/null)
    [ -n "$w" ] && log_hint "you used ssl_protocols (underscore) — correct is ssl-protocols (hyphen)"
fi

check_start "value is exactly 'TLSv1.3'"
if [ "$v" = "TLSv1.3" ]; then check_pass
else
    check_fail "got '$v' — must be exactly TLSv1.3"
    case "$v" in
        TLS1.3) log_hint "missing 'v' — should be TLSv1.3" ;;
        *tls*|*Tlsv*) log_hint "wrong case — must be TLSv1.3 (TLS upper, v lower)" ;;
        *1.2*1.3*) log_hint "you allowed TLS 1.2 too — task says ONLY 1.3" ;;
    esac
fi

check_start "NGINX controller Deployment healthy"
r=$(kubectl get deploy ingress-nginx-controller -n $NS -o jsonpath='{.status.readyReplicas}' 2>/dev/null || echo 0)
d=$(kubectl get deploy ingress-nginx-controller -n $NS -o jsonpath='{.spec.replicas}' 2>/dev/null || echo 0)
if [ "$r" = "$d" ] && [ "$r" != "0" ]; then check_pass
else check_fail "$r/$d ready"
fi

check_start "controller logs show reload after your change"
logs=$(kubectl logs -n $NS -l app.kubernetes.io/name=ingress-nginx --tail=200 2>/dev/null || true)
if echo "$logs" | grep -qiE 'reload|Configuration changes'; then check_pass
else
    check_fail "no reload in recent logs"
    log_hint "wait 15s and re-verify — reload is triggered by ConfigMap watch"
fi

verify_summary
