#!/usr/bin/env bash
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
require_root
log_step "Restoring safe defaults"
rm -f /etc/sysctl.d/99-kubernetes.conf /etc/sysctl.d/99-kubernetes-cri.conf
rm -f /etc/modules-load.d/br_netfilter.conf
modprobe br_netfilter 2>/dev/null || true
sysctl -w net.ipv4.ip_forward=1 >/dev/null 2>&1 || true
sysctl -w net.bridge.bridge-nf-call-iptables=1 >/dev/null 2>&1 || true
sysctl -w net.bridge.bridge-nf-call-ip6tables=1 >/dev/null 2>&1 || true
log_ok "Scenario 05 cleaned"
