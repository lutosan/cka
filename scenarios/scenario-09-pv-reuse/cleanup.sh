#!/usr/bin/env bash
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/cleanup.sh"
log_step "Removing scenario-09 resources"
safe_delete_ns mariadb
# Patch out finalizers then delete (Retain PVs can be stubborn)
kubectl patch pv mariadb-pv -p '{"metadata":{"finalizers":null}}' >/dev/null 2>&1 || true
kubectl delete pv mariadb-pv --ignore-not-found=true --force --grace-period=0 >/dev/null 2>&1 || true
log_ok "Scenario 09 cleaned"
