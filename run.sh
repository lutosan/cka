#!/usr/bin/env bash
# run.sh — master runner for CKA v2 practice lab
#
# Usage:
#   ./run.sh list                   # show all scenarios with primary env
#   ./run.sh info <num>             # print scenario README
#   ./run.sh setup <num>            # spin up the broken state
#   ./run.sh verify <num>           # check your solution
#   ./run.sh cleanup <num>          # tear down that scenario only
#   ./run.sh cleanup-all            # tear down every scenario
#   ./run.sh env                    # print detected environment
#   ./run.sh doctor                 # print env + list which scenarios can run here
#   ./run.sh drill                  # random scenario (appropriate to env)

set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib/common.sh"
source "$SCRIPT_DIR/lib/detect-env.sh"

scenario_dir() {
    local num="$1"
    num=$(printf "%02d" "${num#0}" 2>/dev/null || echo "$num")
    local match
    match=$(find "$SCRIPT_DIR/scenarios" -maxdepth 1 -type d -name "scenario-${num}-*" | head -1)
    if [ -z "$match" ]; then
        log_fail "no scenario numbered '$num' found"
        exit 1
    fi
    echo "$match"
}

# Build a list of scenarios → {num, slug, primary_env}
# primary_env is parsed from each scenario's README (line: "Primary environment: X")
_list_scenarios() {
    local d num slug
    for d in "$SCRIPT_DIR"/scenarios/scenario-*/; do
        [ -d "$d" ] || continue
        name=$(basename "$d")
        num="${name#scenario-}"; num="${num%%-*}"
        slug="${name#scenario-??-}"
        primary_env="unknown"
        if [ -f "$d/README.md" ]; then
            # README has a line like: **Primary environment: KodeKloud**
            line=$(grep -m1 -iE 'primary environment' "$d/README.md" 2>/dev/null || true)
            if [ -n "$line" ]; then
                # strip everything before colon, then strip markdown stars and spaces
                primary_env=$(echo "$line" | sed -E 's/^[^:]*:[[:space:]]*//' | tr -d '*' | awk '{print $1}')
                [ -z "$primary_env" ] && primary_env="unknown"
            fi
        fi
        echo "$num|$slug|$primary_env"
    done | sort
}

cmd_list() {
    banner "CKA v2 — Scenarios"
    printf "  ${BOLD}%-4s %-38s %s${RESET}\n" "#" "Scenario" "Primary Env"
    printf "  %s\n" "──────────────────────────────────────────────────────────"
    _list_scenarios | while IFS='|' read -r num slug env; do
        # Color by env
        case "$env" in
            Killercoda) envc="${PURPLE}${env}${RESET}" ;;
            KodeKloud)  envc="${CYAN}${env}${RESET}" ;;
            Either)     envc="${GREEN}${env}${RESET}" ;;
            *)          envc="${YELLOW}${env}${RESET}" ;;
        esac
        printf "  ${BOLD}%-4s${RESET} %-38s %b\n" "$num" "$slug" "$envc"
    done
    echo
    echo -e "${CYAN}Run:${RESET}  ./run.sh setup <num>   then   ./run.sh verify <num>"
    echo -e "${CYAN}Info:${RESET} ./run.sh info <num>    (prints the scenario README)"
}

cmd_info() {
    local num="$1"
    local d; d=$(scenario_dir "$num")
    if [ -f "$d/README.md" ]; then
        cat "$d/README.md"
    else
        log_fail "no README.md in $d"
    fi
}

cmd_setup() {
    local num="$1"
    local d; d=$(scenario_dir "$num")
    banner "Setup — $(basename "$d")"
    cd "$d"
    bash ./setup.sh
}

cmd_verify() {
    local num="$1"
    local d; d=$(scenario_dir "$num")
    banner "Verify — $(basename "$d")"
    cd "$d"
    bash ./verify.sh
}

cmd_cleanup() {
    local num="$1"
    local d; d=$(scenario_dir "$num")
    banner "Cleanup — $(basename "$d")"
    cd "$d"
    bash ./cleanup.sh
}

cmd_cleanup_all() {
    banner "Cleanup ALL scenarios"
    local d
    for d in "$SCRIPT_DIR"/scenarios/scenario-*/; do
        local name=$(basename "$d")
        log_step "cleaning $name"
        bash "$d/cleanup.sh" 2>/dev/null || log_warn "  issue cleaning $name (continuing)"
    done
    log_ok "all scenarios cleaned"
}

cmd_env() {
    banner "Environment detection"
    detect_env
    print_env_summary
}

cmd_doctor() {
    banner "Preflight doctor"
    detect_env
    print_env_summary
    echo -e "${BOLD}Scenario fit${RESET}"
    _list_scenarios | while IFS='|' read -r num slug env; do
        local fit="" note=""
        case "$slug" in
            *api-server-recovery*|*apiserver*)
                if [ "$ENV_HAS_MANIFESTS" = "yes" ]; then fit="${GREEN}fits${RESET}"
                else fit="${RED}blocked${RESET}"; note="needs /etc/kubernetes/manifests"; fi ;;
            *sysctl*|*node-admin*|*cri-dockerd*)
                if [ "$ENV_HAS_APT" = "yes" ] && [ "$ENV_HAS_SYSTEMD" = "yes" ]; then fit="${GREEN}fits${RESET}"
                else fit="${RED}blocked${RESET}"; note="needs apt + systemd"; fi ;;
            *network-policy*|*networkpolicy*)
                if [ "$ENV_ENFORCES_POLICY" = "yes" ]; then fit="${GREEN}fits (live)${RESET}"
                else fit="${YELLOW}partial${RESET}"; note="CNI won't enforce — structural check only"; fi ;;
            *resource-rebalance*)
                if [ -n "$ENV_NODE_CPU_M_MIN" ] && [ "$ENV_NODE_CPU_M_MIN" -lt 4000 ] 2>/dev/null; then
                    fit="${GREEN}fits${RESET}"
                else
                    fit="${YELLOW}may be hard${RESET}"; note="nodes too large for realistic pressure"; fi ;;
            *cni*) 
                if [ "$ENV_CNI" = "calico" ]; then fit="${GREEN}fits${RESET}"
                elif [ "$ENV_CNI" = "flannel" ]; then fit="${YELLOW}needs Calico install${RESET}"
                else fit="${YELLOW}check${RESET}"; fi ;;
            *) fit="${GREEN}fits${RESET}" ;;
        esac
        printf "  %-4s %-38s %b %s\n" "$num" "$slug" "$fit" "${note:+ ($note)}"
    done
}

cmd_drill() {
    local all=()
    while IFS='|' read -r num _ _; do all+=("$num"); done < <(_list_scenarios)
    local pick="${all[RANDOM % ${#all[@]}]}"
    banner "Drill — random scenario: $pick"
    cmd_setup "$pick"
}

case "${1:-}" in
    list)         cmd_list ;;
    info)         shift; cmd_info "${1:?scenario num required}" ;;
    setup)        shift; cmd_setup "${1:?scenario num required}" ;;
    verify)       shift; cmd_verify "${1:?scenario num required}" ;;
    cleanup)      shift; cmd_cleanup "${1:?scenario num required}" ;;
    cleanup-all)  cmd_cleanup_all ;;
    env)          cmd_env ;;
    doctor)       cmd_doctor ;;
    drill)        cmd_drill ;;
    ""|help|-h|--help)
        cat <<EOF
CKA v2 practice runner

Usage:
  ./run.sh list               show all scenarios with primary environment
  ./run.sh info <num>         print scenario README
  ./run.sh setup <num>        spin up broken state
  ./run.sh verify <num>       check your solution
  ./run.sh cleanup <num>      tear down that scenario
  ./run.sh cleanup-all        tear down everything
  ./run.sh env                show detected environment
  ./run.sh doctor             show env + which scenarios fit here
  ./run.sh drill              run a random scenario

Examples:
  ./run.sh doctor
  ./run.sh setup 01
  ./run.sh verify 01
  ./run.sh cleanup 01
EOF
        ;;
    *) log_fail "unknown command: $1"; exit 1 ;;
esac
