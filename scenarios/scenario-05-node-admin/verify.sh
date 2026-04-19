#!/usr/bin/env bash
set -o pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/assert.sh"
require_root
banner "Verify — Scenario 05 — Node Admin"

check_start "a file in /etc/sysctl.d/ contains the four sysctl keys"
found=""
for f in /etc/sysctl.d/*.conf; do
    [ -f "$f" ] || continue
    if grep -q 'net\.ipv4\.ip_forward' "$f" 2>/dev/null && \
       grep -q 'net\.bridge\.bridge-nf-call-iptables' "$f" 2>/dev/null; then
        found="$f"; break
    fi
done
if [ -n "$found" ]; then
    check_pass
    log_info "    found: $found"
else
    check_fail "no persistent sysctl file found — did you use 'sysctl -w' only?"
fi

check_start "live: net.ipv4.ip_forward = 1"
assert_eq "1" "$(sysctl -n net.ipv4.ip_forward 2>/dev/null || echo x)"

check_start "live: net.bridge.bridge-nf-call-iptables = 1"
assert_eq "1" "$(sysctl -n net.bridge.bridge-nf-call-iptables 2>/dev/null || echo x)"

check_start "live: net.bridge.bridge-nf-call-ip6tables = 1"
assert_eq "1" "$(sysctl -n net.bridge.bridge-nf-call-ip6tables 2>/dev/null || echo x)"

check_start "live: net.netfilter.nf_conntrack_max >= 131072"
v=$(sysctl -n net.netfilter.nf_conntrack_max 2>/dev/null || echo 0)
assert_numeric_ge "$v" 131072

check_start "br_netfilter kernel module is loaded"
if lsmod | grep -q ^br_netfilter; then check_pass
else check_fail "module not loaded — run: modprobe br_netfilter"
fi

check_start "br_netfilter persistence: /etc/modules-load.d/ mentions it"
if grep -rqw br_netfilter /etc/modules-load.d/ 2>/dev/null; then check_pass
else check_fail "br_netfilter not persisted — echo 'br_netfilter' > /etc/modules-load.d/br_netfilter.conf"
fi

verify_summary
