#!/usr/bin/env bash
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/cleanup.sh"
require_cluster
banner "Scenario 09 — PVC + Released PV reuse"

log_step "Cleanup prior state"
safe_delete_ns mariadb
for i in {1..15}; do kubectl get ns mariadb >/dev/null 2>&1 || break; sleep 2; done
kubectl delete pv mariadb-pv --ignore-not-found=true >/dev/null 2>&1 || true

log_step "Creating namespace mariadb"
kubectl create namespace mariadb >/dev/null

log_step "Creating hostPath PV with Retain policy"
cat <<'YAML' | kubectl apply -f - >/dev/null
apiVersion: v1
kind: PersistentVolume
metadata:
  name: mariadb-pv
  labels:
    type: local
spec:
  capacity:
    storage: 250Mi
  accessModes:
  - ReadWriteOnce
  persistentVolumeReclaimPolicy: Retain
  storageClassName: ""
  hostPath:
    path: /tmp/mariadb-data
    type: DirectoryOrCreate
YAML

log_step "Simulating Released state — patching claimRef to nonexistent PVC"
kubectl patch pv mariadb-pv --type=merge -p '{
  "spec": {
    "claimRef": {
      "apiVersion": "v1",
      "kind": "PersistentVolumeClaim",
      "name": "old-deleted-pvc",
      "namespace": "mariadb"
    }
  }
}' >/dev/null

sleep 2
log_step "Current PV state:"
kubectl get pv mariadb-pv

task_box "
  PV 'mariadb-pv' is in Released state (claimRef blocks rebinding).
  Recover the MariaDB deployment so it reuses this exact PV.

  Step 1 — make PV Available:
    kubectl patch pv mariadb-pv -p '{\"spec\":{\"claimRef\":null}}'

  Step 2 — create PVC (namespace 'mariadb', name 'mariadb-pvc'):
    - accessModes: [ReadWriteOnce]
    - storageClassName: \"\"          (empty string — static binding!)
    - resources.requests.storage: 250Mi
    - PVC must end up Bound to mariadb-pv

  Step 3 — create a Deployment 'mariadb' in namespace 'mariadb' that mounts the PVC
    (use the manifest at manifests/deployment.yaml, or write your own — must reference mariadb-pvc)

  Verify will check ALL of: PV Bound, PVC Bound, Deployment mounts PVC, pod Running.
"

hint_box "storageClassName: \"\" (empty string) tells Kubernetes: no dynamic provisioning — use an available PV"
trap_box "Creating PVC without clearing claimRef first = PVC stays Pending forever"
echo
log_info "When ready: ./run.sh verify 09"
print_elapsed
