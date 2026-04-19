#!/usr/bin/env bash
# lib/detect-env.sh — detect cluster and node characteristics so scenarios
# can degrade gracefully. Source this AFTER lib/common.sh.
#
# Sets globals:
#   ENV_K8S_DISTRO      kubeadm | k3s | unknown
#   ENV_HAS_MANIFESTS   yes | no     (does /etc/kubernetes/manifests exist on this host?)
#   ENV_NODE_OS         ubuntu | debian | alpine | rhel | other | unknown
#   ENV_HAS_APT         yes | no
#   ENV_HAS_SYSTEMD     yes | no
#   ENV_CNI             calico | cilium | flannel | weave | unknown
#   ENV_ENFORCES_POLICY yes | no | unknown
#   ENV_METRICS_SERVER  yes | no
#   ENV_INGRESS_NGINX   yes | no
#   ENV_GATEWAY_API     yes | no
#   ENV_NODE_CPU_M_MIN  smallest node allocatable CPU in millicores (or empty)

detect_env() {
    # K8s distro + static manifests directory
    if [ -d /etc/kubernetes/manifests ] && ls /etc/kubernetes/manifests/*.yaml >/dev/null 2>&1; then
        ENV_HAS_MANIFESTS="yes"
        ENV_K8S_DISTRO="kubeadm"
    elif [ -f /etc/rancher/k3s/k3s.yaml ] || pgrep -f 'k3s server' >/dev/null 2>&1; then
        ENV_HAS_MANIFESTS="no"
        ENV_K8S_DISTRO="k3s"
    else
        ENV_HAS_MANIFESTS="no"
        ENV_K8S_DISTRO="unknown"
    fi

    # Node OS (on the host running this script)
    ENV_NODE_OS="unknown"
    if [ -f /etc/os-release ]; then
        . /etc/os-release 2>/dev/null || true
        case "${ID:-}" in
            ubuntu)   ENV_NODE_OS="ubuntu" ;;
            debian)   ENV_NODE_OS="debian" ;;
            alpine)   ENV_NODE_OS="alpine" ;;
            rhel|centos|rocky|almalinux) ENV_NODE_OS="rhel" ;;
            *)        ENV_NODE_OS="other" ;;
        esac
    fi

    # apt / systemd
    ENV_HAS_APT="no"
    command -v apt-get >/dev/null 2>&1 && ENV_HAS_APT="yes"
    ENV_HAS_SYSTEMD="no"
    if command -v systemctl >/dev/null 2>&1; then
        # systemctl may exist even without an active systemd (containers)
        systemctl is-system-running >/dev/null 2>&1 && ENV_HAS_SYSTEMD="yes" || ENV_HAS_SYSTEMD="no"
    fi

    # CNI detection — only meaningful if we can reach the cluster
    ENV_CNI="unknown"
    ENV_ENFORCES_POLICY="unknown"
    if kubectl cluster-info >/dev/null 2>&1; then
        if kubectl get pods -n kube-system -l k8s-app=calico-node --no-headers 2>/dev/null | grep -q .; then
            ENV_CNI="calico"
            ENV_ENFORCES_POLICY="yes"
        elif kubectl get pods -n kube-system -l k8s-app=cilium --no-headers 2>/dev/null | grep -q .; then
            ENV_CNI="cilium"
            ENV_ENFORCES_POLICY="yes"
        elif kubectl get pods -n kube-system -l name=weave-net --no-headers 2>/dev/null | grep -q .; then
            ENV_CNI="weave"
            ENV_ENFORCES_POLICY="yes"
        elif kubectl get pods -n kube-system -l app=flannel --no-headers 2>/dev/null | grep -q . \
          || kubectl get pods -n kube-flannel --no-headers 2>/dev/null | grep -q .; then
            ENV_CNI="flannel"
            ENV_ENFORCES_POLICY="no"
        fi

        # metrics-server
        if kubectl get deployment metrics-server -n kube-system >/dev/null 2>&1; then
            ENV_METRICS_SERVER="yes"
        else
            ENV_METRICS_SERVER="no"
        fi

        # ingress-nginx
        if kubectl get deployment -n ingress-nginx ingress-nginx-controller >/dev/null 2>&1 \
           || kubectl get deployment -n ingress-nginx nginx-ingress-controller >/dev/null 2>&1; then
            ENV_INGRESS_NGINX="yes"
        else
            ENV_INGRESS_NGINX="no"
        fi

        # Gateway API CRDs
        if kubectl get crd gateways.gateway.networking.k8s.io >/dev/null 2>&1; then
            ENV_GATEWAY_API="yes"
        else
            ENV_GATEWAY_API="no"
        fi

        # Smallest node CPU in millicores (useful for resource-rebalance)
        ENV_NODE_CPU_M_MIN=$(kubectl get nodes -o jsonpath='{range .items[*]}{.status.allocatable.cpu}{"\n"}{end}' 2>/dev/null | \
            awk '{
                if ($0 ~ /^[0-9]+$/)     { print $0 * 1000 }
                else if ($0 ~ /m$/)      { sub(/m$/,""); print $0 }
                else                     { next }
            }' | sort -n | head -1)
    else
        ENV_METRICS_SERVER="unknown"
        ENV_INGRESS_NGINX="unknown"
        ENV_GATEWAY_API="unknown"
        ENV_NODE_CPU_M_MIN=""
    fi
}

print_env_summary() {
    echo -e "${PURPLE}${BOLD}Detected environment${RESET}"
    echo -e "  ${PURPLE}│${RESET} K8s distro:       ${BOLD}$ENV_K8S_DISTRO${RESET}"
    echo -e "  ${PURPLE}│${RESET} Static manifests: ${BOLD}$ENV_HAS_MANIFESTS${RESET}"
    echo -e "  ${PURPLE}│${RESET} Node OS:          ${BOLD}$ENV_NODE_OS${RESET}"
    echo -e "  ${PURPLE}│${RESET} apt available:    ${BOLD}$ENV_HAS_APT${RESET}"
    echo -e "  ${PURPLE}│${RESET} systemd active:   ${BOLD}$ENV_HAS_SYSTEMD${RESET}"
    echo -e "  ${PURPLE}│${RESET} CNI:              ${BOLD}$ENV_CNI${RESET}"
    echo -e "  ${PURPLE}│${RESET} Enforces policy:  ${BOLD}$ENV_ENFORCES_POLICY${RESET}"
    echo -e "  ${PURPLE}│${RESET} metrics-server:   ${BOLD}$ENV_METRICS_SERVER${RESET}"
    echo -e "  ${PURPLE}│${RESET} ingress-nginx:    ${BOLD}$ENV_INGRESS_NGINX${RESET}"
    echo -e "  ${PURPLE}│${RESET} Gateway API CRDs: ${BOLD}$ENV_GATEWAY_API${RESET}"
    echo -e "  ${PURPLE}└─${RESET} Smallest node CPU (m): ${BOLD}${ENV_NODE_CPU_M_MIN:-n/a}${RESET}"
    echo
}

# Guards — call these at start of setup.sh when a feature is required
require_static_manifests() {
    if [ "$ENV_HAS_MANIFESTS" != "yes" ]; then
        log_fail "This scenario needs /etc/kubernetes/manifests (kubeadm-style static pods)."
        log_fail "Current environment: $ENV_K8S_DISTRO — manifests=$ENV_HAS_MANIFESTS"
        log_hint "Use Killercoda 'Kubernetes Cluster' scenario (Ubuntu + kubeadm)."
        exit 2
    fi
}

require_apt() {
    if [ "$ENV_HAS_APT" != "yes" ]; then
        log_fail "This scenario needs apt-get (Ubuntu/Debian on the node running this script)."
        log_fail "Current node OS: $ENV_NODE_OS  apt=$ENV_HAS_APT"
        log_hint "Use Killercoda — nodes are Ubuntu with full apt."
        exit 2
    fi
}

require_systemd() {
    if [ "$ENV_HAS_SYSTEMD" != "yes" ]; then
        log_fail "This scenario needs a working systemd on the node."
        log_hint "Use Killercoda — controlplane and node01 run systemd."
        exit 2
    fi
}

warn_policy_enforcement() {
    case "$ENV_ENFORCES_POLICY" in
        yes)     log_ok "CNI ($ENV_CNI) enforces NetworkPolicy — live traffic tests will be accurate." ;;
        no)      log_warn "CNI ($ENV_CNI) does NOT enforce NetworkPolicy — verify will do STRUCTURAL checks only."
                 log_warn "For real enforcement tests use Killercoda with Calico." ;;
        unknown) log_warn "Could not determine CNI — policy enforcement is uncertain." ;;
    esac
}
