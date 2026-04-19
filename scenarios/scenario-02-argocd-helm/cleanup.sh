#!/usr/bin/env bash
# scenarios/scenario-02-argocd-helm/cleanup.sh
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/cleanup.sh"

log_step "Removing scenario-02 resources"
remove_helm_release argocd argocd
safe_delete_ns argocd
safe_delete_argoproj_crds
log_ok "Scenario 02 cleaned"
