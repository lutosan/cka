#!/usr/bin/env bash
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
log_step "Removing scenario-06 storage-class"
kubectl delete storageclass storage-class --ignore-not-found=true >/dev/null 2>&1 || true
log_ok "Scenario 06 cleaned (existing cluster SCs untouched)"
