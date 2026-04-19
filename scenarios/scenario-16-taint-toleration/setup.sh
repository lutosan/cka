#!/usr/bin/env bash
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/cleanup.sh"
require_cluster
banner "Scenario 16 — Taint + Toleration"

log_step "Cleanup prior state"
safe_delete_ns prod-app
for i in {1..15}; do kubectl get ns prod-app >/dev/null 2>&1 || break; sleep 2; done
untaint_all_nodes environment

# Pick the first node (prefer a worker if available)
TARGET_NODE=$(kubectl get nodes -o jsonpath='{range .items[?(@.spec.unschedulable!=true)]}{.metadata.name}{" "}{.metadata.labels.node-role\.kubernetes\.io/control-plane}{"\n"}{end}' 2>/dev/null | awk '$2=="" {print $1; exit}')
# Fallback to any node
[ -z "$TARGET_NODE" ] && TARGET_NODE=$(kubectl get nodes -o jsonpath='{.items[0].metadata.name}')

log_step "Tainting node '$TARGET_NODE' with environment=prod:NoSchedule"
kubectl taint node "$TARGET_NODE" environment=prod:NoSchedule --overwrite >/dev/null

log_step "Labeling the same node so the Deployment will target it"
kubectl label node "$TARGET_NODE" workload=prod --overwrite >/dev/null

kubectl create namespace prod-app >/dev/null

cat <<YAML | kubectl apply -n prod-app -f - >/dev/null
apiVersion: apps/v1
kind: Deployment
metadata: {name: prod-worker}
spec:
  replicas: 2
  selector: {matchLabels: {app: prod-worker}}
  template:
    metadata: {labels: {app: prod-worker}}
    spec:
      nodeSelector:
        workload: prod
      containers:
      - name: app
        image: nginx:stable-alpine
        resources:
          requests: {cpu: "50m", memory: "32Mi"}
YAML

sleep 8
kubectl get pods -n prod-app -o wide

task_box "
  Node '$TARGET_NODE' was tainted with:  environment=prod:NoSchedule
  Deployment 'prod-worker' in namespace 'prod-app' must run on THAT node
  (nodeSelector workload=prod forces it). But pods are Pending because
  of the taint.

  Add the correct TOLERATION to the Deployment:
    key:      environment
    operator: Equal
    value:    prod
    effect:   NoSchedule

  Pods must become Running after your change.
"

hint_box "kubectl describe pod <pending-pod> | grep -A4 Events  → confirms the untolerated taint message"
trap_box "toleration goes in spec.template.spec.tolerations — NOT in spec alone"
echo
log_info "When ready: ./run.sh verify 16"
print_elapsed
