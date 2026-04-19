#!/usr/bin/env bash
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/detect-env.sh"
require_root
detect_env
banner "Scenario 05 — Node Admin: sysctl + package"

require_apt
require_systemd

log_step "Cleanup prior state"
rm -f /etc/sysctl.d/99-kubernetes.conf /etc/sysctl.d/99-kubernetes-cri.conf
rm -f /etc/modules-load.d/br_netfilter.conf

log_step "Breaking sysctl values (setting to 0)"
# br_netfilter must be loaded for bridge sysctls to accept writes — load then zero
modprobe br_netfilter 2>/dev/null || true
sysctl -w net.ipv4.ip_forward=0 >/dev/null 2>&1 || true
sysctl -w net.bridge.bridge-nf-call-iptables=0 >/dev/null 2>&1 || true
sysctl -w net.bridge.bridge-nf-call-ip6tables=0 >/dev/null 2>&1 || true

log_step "Unloading br_netfilter so you have to reload it"
# Some distros pin this module — best-effort unload
rmmod br_netfilter 2>/dev/null || log_warn "could not rmmod br_netfilter (may be pinned) — still need to persist via modules-load.d"

log_step "Current state after sabotage:"
echo "  ip_forward:                        $(sysctl -n net.ipv4.ip_forward 2>/dev/null || echo missing)"
echo "  bridge-nf-call-iptables:           $(sysctl -n net.bridge.bridge-nf-call-iptables 2>/dev/null || echo 'missing — br_netfilter unloaded')"
echo "  br_netfilter loaded:               $(lsmod | grep -q ^br_netfilter && echo yes || echo no)"
echo "  /etc/sysctl.d/99-kubernetes.conf:  $([ -f /etc/sysctl.d/99-kubernetes.conf ] && echo present || echo absent)"
echo "  /etc/modules-load.d/br_netfilter:  $([ -f /etc/modules-load.d/br_netfilter.conf ] && echo present || echo absent)"

task_box "
  On this Kubernetes worker node (as root):

  TASK A — Persistent sysctl config, these four values:
      net.bridge.bridge-nf-call-iptables  = 1
      net.bridge.bridge-nf-call-ip6tables = 1
      net.ipv4.ip_forward                 = 1
      net.netfilter.nf_conntrack_max      = 131072

    - Must use a file in /etc/sysctl.d/  (NOT sysctl -w)
    - Apply immediately with:  sysctl --system

  TASK B — Kernel module persistence:
    - Load br_netfilter now:           modprobe br_netfilter
    - Persist for future reboots:      echo br_netfilter > /etc/modules-load.d/br_netfilter.conf

  Verify with:  ./run.sh verify 05  (as root)
"

hint_box "cat <<EOF | tee /etc/sysctl.d/99-kubernetes.conf ... EOF ; sysctl --system"
trap_box "sysctl -w is temporary — exam grader checks persistence"
echo
log_info "When ready (as root): ./run.sh verify 05"
print_elapsed
