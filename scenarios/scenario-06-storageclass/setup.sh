#!/usr/bin/env bash
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
require_cluster
banner "Scenario 06 — StorageClass default + WaitForFirstConsumer"

log_step "Cleanup prior scenario state"
kubectl delete storageclass storage-class --ignore-not-found=true >/dev/null 2>&1 || true

log_step "Current StorageClasses:"
kubectl get sc 2>/dev/null || echo "(none)"

log_step "Available provisioners on this cluster (for reference):"
kubectl get sc -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.provisioner}{"\n"}{end}' 2>/dev/null || true

task_box "
  Create a StorageClass that becomes the cluster DEFAULT.

  Required spec:
    name:               storage-class
    annotation:         storageclass.kubernetes.io/is-default-class: \"true\"
    volumeBindingMode:  WaitForFirstConsumer
    reclaimPolicy:      Delete
    provisioner:        pick one that EXISTS (e.g. rancher.io/local-path, k8s.io/minikube-hostpath, kubernetes.io/no-provisioner)

  If another SC is already default, remove its default annotation FIRST.
  Exactly ONE default must remain after your changes.
"

hint_box "Check which SC is currently default:  kubectl get sc  → look for (default) in NAME column"
trap_box "Annotation value must be STRING \"true\" in quotes — not boolean true"
echo
log_info "When ready: ./run.sh verify 06"
print_elapsed
