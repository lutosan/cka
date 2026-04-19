#!/usr/bin/env bash
set -o pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/assert.sh"
require_cluster
banner "Verify — Scenario 06 — StorageClass"

check_start "StorageClass 'storage-class' exists"
assert_resource_exists storageclass storage-class

check_start "is-default-class annotation = \"true\""
v=$(kubectl get sc storage-class -o jsonpath='{.metadata.annotations.storageclass\.kubernetes\.io/is-default-class}' 2>/dev/null)
assert_eq "true" "$v"

check_start "volumeBindingMode = WaitForFirstConsumer"
v=$(kubectl get sc storage-class -o jsonpath='{.volumeBindingMode}' 2>/dev/null)
assert_eq "WaitForFirstConsumer" "$v"

check_start "reclaimPolicy = Delete"
v=$(kubectl get sc storage-class -o jsonpath='{.reclaimPolicy}' 2>/dev/null)
assert_eq "Delete" "$v"

check_start "provisioner is set"
v=$(kubectl get sc storage-class -o jsonpath='{.provisioner}' 2>/dev/null)
assert_not_empty "$v"

check_start "exactly ONE default StorageClass in cluster"
n=$(kubectl get sc -o json 2>/dev/null | \
    grep -c '"storageclass.kubernetes.io/is-default-class": "true"' || echo 0)
if [ "$n" = "1" ]; then check_pass
else check_fail "$n default StorageClasses found (must be exactly 1)"
     kubectl get sc 2>&1 | head -8 | sed 's/^/         /'
fi

verify_summary
