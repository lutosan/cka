#!/usr/bin/env bash
# lib/common.sh — shared helpers for CKA v2 scenarios.
# Source this from setup/verify/cleanup scripts with:
#   source "$(dirname "$0")/../../lib/common.sh"

# ── Colors ──────────────────────────────────────────────────────────────────
if [ -t 1 ]; then
    RED='\033[0;31m'
    GREEN='\033[0;32m'
    YELLOW='\033[1;33m'
    BLUE='\033[0;34m'
    CYAN='\033[0;36m'
    PURPLE='\033[0;35m'
    BOLD='\033[1m'
    DIM='\033[2m'
    RESET='\033[0m'
else
    RED='' GREEN='' YELLOW='' BLUE='' CYAN='' PURPLE='' BOLD='' DIM='' RESET=''
fi

# ── Logging primitives ──────────────────────────────────────────────────────
log_info()  { echo -e "${BLUE}[INFO]${RESET} $*"; }
log_step()  { echo -e "${CYAN}[STEP]${RESET} $*"; }
log_warn()  { echo -e "${YELLOW}[WARN]${RESET} $*"; }
log_ok()    { echo -e "${GREEN}[ OK ]${RESET} $*"; }
log_fail()  { echo -e "${RED}[FAIL]${RESET} $*"; }
log_hint()  { echo -e "${YELLOW}  hint:${RESET} $*"; }
log_env()   { echo -e "${PURPLE}[ENV ]${RESET} $*"; }

banner() {
    local title="$1"
    local line
    line=$(printf '%*s' "${#title}" '' | tr ' ' '=')
    echo
    echo -e "${BOLD}${BLUE}${line}${RESET}"
    echo -e "${BOLD}${BLUE}${title}${RESET}"
    echo -e "${BOLD}${BLUE}${line}${RESET}"
    echo
}

task_box() {
    echo
    echo -e "${BOLD}${YELLOW}┌─ YOUR TASK ─────────────────────────────────────────────┐${RESET}"
    echo -e "$*"
    echo -e "${BOLD}${YELLOW}└─────────────────────────────────────────────────────────┘${RESET}"
    echo
}

hint_box() {
    echo -e "${CYAN}${BOLD}HINT:${RESET} $*"
}

trap_box() {
    echo -e "${RED}${BOLD}TRAP:${RESET} $*"
}

# ── Prerequisite helpers ────────────────────────────────────────────────────
require_cmd() {
    local c="$1"
    if ! command -v "$c" >/dev/null 2>&1; then
        log_fail "required command not found: $c"
        return 1
    fi
}

require_kubectl() {
    require_cmd kubectl || exit 1
    if ! kubectl version --client >/dev/null 2>&1; then
        log_fail "kubectl installed but not functional"
        exit 1
    fi
}

require_cluster() {
    require_kubectl
    if ! kubectl cluster-info >/dev/null 2>&1; then
        log_fail "cannot reach Kubernetes API server"
        log_hint "check: kubectl config current-context"
        exit 1
    fi
}

require_root() {
    if [ "$(id -u)" -ne 0 ]; then
        log_fail "this script must run as root (use: sudo -i)"
        exit 1
    fi
}

require_helm() {
    if ! command -v helm >/dev/null 2>&1; then
        log_warn "helm not found — attempting to install Helm v3"
        if command -v curl >/dev/null 2>&1; then
            curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash >/dev/null 2>&1 || {
                log_fail "helm install failed"
                return 1
            }
        else
            log_fail "curl not available — install helm manually"
            return 1
        fi
    fi
    return 0
}

# ── Timer ───────────────────────────────────────────────────────────────────
SCENARIO_START_TIME=$(date +%s)
print_elapsed() {
    local now elapsed m s
    now=$(date +%s)
    elapsed=$((now - SCENARIO_START_TIME))
    m=$((elapsed / 60))
    s=$((elapsed % 60))
    echo -e "${CYAN}[TIME]${RESET} elapsed: ${m}m${s}s"
}

# ── Wait helpers ────────────────────────────────────────────────────────────
wait_for_pods() {
    local ns="$1" selector="$2" timeout="${3:-120}"
    log_step "waiting up to ${timeout}s for pods in ns=$ns selector=$selector"
    kubectl wait --for=condition=ready pod \
        -n "$ns" -l "$selector" \
        --timeout="${timeout}s" >/dev/null 2>&1 || {
        log_warn "pods not all ready within ${timeout}s"
        kubectl get pods -n "$ns" -l "$selector" 2>/dev/null || true
        return 1
    }
    return 0
}

# Wait for a specific condition via repeated jsonpath check
wait_for_jsonpath() {
    local resource="$1" jsonpath="$2" expected="$3" timeout="${4:-60}"
    local i=0 actual=""
    while [ $i -lt $timeout ]; do
        actual=$(kubectl get "$resource" -o jsonpath="$jsonpath" 2>/dev/null || echo "")
        if [ "$actual" = "$expected" ]; then
            return 0
        fi
        sleep 2
        i=$((i+2))
    done
    return 1
}
