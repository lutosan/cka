#!/usr/bin/env bash
# lib/assert.sh — unified assertions for verify.sh scripts.
# Source this AFTER lib/common.sh.

__CHECKS_TOTAL=0
__CHECKS_PASSED=0

check_start() {
    __CHECKS_TOTAL=$((__CHECKS_TOTAL + 1))
    echo -en "${BLUE}[CHECK $__CHECKS_TOTAL]${RESET} $* ... "
}

check_pass() {
    __CHECKS_PASSED=$((__CHECKS_PASSED + 1))
    echo -e "${GREEN}PASS${RESET}"
}

check_fail() {
    echo -e "${RED}FAIL${RESET}"
    if [ -n "${1:-}" ]; then
        echo -e "       ${RED}→${RESET} $*"
    fi
}

# assert_eq EXPECTED ACTUAL [MESSAGE]
assert_eq() {
    local expected="$1" actual="$2" msg="${3:-}"
    if [ "$expected" = "$actual" ]; then
        check_pass
        return 0
    else
        check_fail "expected='$expected'  got='$actual'  $msg"
        return 1
    fi
}

assert_not_empty() {
    local v="$1" msg="${2:-}"
    if [ -n "$v" ]; then
        check_pass; return 0
    else
        check_fail "value is empty  $msg"; return 1
    fi
}

assert_contains() {
    local haystack="$1" needle="$2" msg="${3:-}"
    if echo "$haystack" | grep -q -- "$needle"; then
        check_pass; return 0
    else
        check_fail "expected to contain '$needle'  got='$haystack'  $msg"; return 1
    fi
}

assert_numeric_ge() {
    local actual="$1" threshold="$2" msg="${3:-}"
    if [ -n "$actual" ] && [ "$actual" -ge "$threshold" ] 2>/dev/null; then
        check_pass; return 0
    else
        check_fail "expected >= $threshold  got='$actual'  $msg"; return 1
    fi
}

# assert_resource_exists KIND NAME [NAMESPACE]
assert_resource_exists() {
    local kind="$1" name="$2" ns="${3:-}"
    local args=("$kind" "$name")
    [ -n "$ns" ] && args+=("-n" "$ns")
    if kubectl get "${args[@]}" >/dev/null 2>&1; then
        check_pass; return 0
    else
        check_fail "resource $kind/$name${ns:+ in $ns} not found"; return 1
    fi
}

# assert_jsonpath KIND NAME NAMESPACE JSONPATH EXPECTED
assert_jsonpath() {
    local kind="$1" name="$2" ns="$3" jp="$4" expected="$5"
    local cmd=("kubectl" "get" "$kind" "$name" "-o" "jsonpath=$jp")
    [ -n "$ns" ] && cmd+=("-n" "$ns")
    local actual
    actual=$("${cmd[@]}" 2>/dev/null || echo "")
    assert_eq "$expected" "$actual"
}

# assert_pod_running NS SELECTOR [COUNT]
assert_pod_running() {
    local ns="$1" sel="$2" count="${3:-1}" timeout=30
    local ok=false running=0
    for i in $(seq 1 $timeout); do
        running=$(kubectl get pods -n "$ns" -l "$sel" --field-selector=status.phase=Running --no-headers 2>/dev/null | wc -l)
        if [ "$running" -ge "$count" ]; then ok=true; break; fi
        sleep 2
    done
    if $ok; then
        check_pass
    else
        check_fail "expected >= $count Running pods in $ns/$sel  got=$running"
    fi
}

# Curl from inside a pod — returns 0 if HTTP succeeds
curl_from_pod() {
    local ns="$1" pod="$2" url="$3" timeout="${4:-4}"
    kubectl exec -n "$ns" "$pod" -- \
        curl -sS --max-time "$timeout" -o /dev/null -w "%{http_code}" "$url" 2>/dev/null | grep -q "^2"
}

assert_endpoint_ok() {
    local ns="$1" pod="$2" url="$3" msg="${4:-}"
    if curl_from_pod "$ns" "$pod" "$url"; then
        check_pass; return 0
    else
        check_fail "expected $pod in $ns to reach $url  $msg"; return 1
    fi
}

assert_endpoint_blocked() {
    local ns="$1" pod="$2" url="$3" msg="${4:-}"
    if curl_from_pod "$ns" "$pod" "$url"; then
        check_fail "expected $pod in $ns to be BLOCKED from $url, but connection succeeded  $msg"; return 1
    else
        check_pass; return 0
    fi
}

verify_summary() {
    echo
    echo -e "${BOLD}──────────────────────────────────────────${RESET}"
    if [ "$__CHECKS_PASSED" -eq "$__CHECKS_TOTAL" ] && [ "$__CHECKS_TOTAL" -gt 0 ]; then
        echo -e "${BOLD}${GREEN}  ALL CHECKS PASSED  ($__CHECKS_PASSED/$__CHECKS_TOTAL)  ✓${RESET}"
        echo -e "${BOLD}──────────────────────────────────────────${RESET}"
        return 0
    else
        echo -e "${BOLD}${RED}  SOME CHECKS FAILED  ($__CHECKS_PASSED/$__CHECKS_TOTAL)  ✗${RESET}"
        echo -e "${BOLD}──────────────────────────────────────────${RESET}"
        return 1
    fi
}
