#!/usr/bin/env bash
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/cleanup.sh"
require_cluster
banner "Scenario 04 — PriorityClass"

log_step "Cleanup prior state"
kubectl delete priorityclass high-priority-user-workload --ignore-not-found=true >/dev/null 2>&1 || true
kubectl delete priorityclass critical-user-workload --ignore-not-found=true >/dev/null 2>&1 || true
safe_delete_ns priority
for i in {1..15}; do kubectl get ns priority >/dev/null 2>&1 || break; sleep 2; done

log_step "Creating pre-existing critical PriorityClass (value=1000000)"
cat <<YAML | kubectl apply -f - >/dev/null
apiVersion: scheduling.k8s.io/v1
kind: PriorityClass
metadata:
  name: critical-user-workload
value: 1000000
globalDefault: false
description: "Pre-existing critical user class — do not modify"
YAML

log_step "Creating namespace + Deployment busybox-logger (no priorityClassName)"
kubectl create namespace priority >/dev/null
cat <<YAML | kubectl apply -n priority -f - >/dev/null
apiVersion: apps/v1
kind: Deployment
metadata:
  name: busybox-logger
spec:
  replicas: 1
  selector:
    matchLabels:
      app: busybox-logger
  template:
    metadata:
      labels:
        app: busybox-logger
    spec:
      containers:
      - name: bb
        image: busybox:stable
        command: ['sh','-c','while true; do echo tick; sleep 10; done']
YAML

kubectl rollout status deployment busybox-logger -n priority --timeout=30s >/dev/null 2>&1 || true

task_box "
  A PriorityClass 'critical-user-workload' exists (value=1000000).

  Your tasks:
    1. Create a PriorityClass named 'high-priority-user-workload'
         * value: EXACTLY one less than critical-user-workload
         * globalDefault: false
         * preemptionPolicy: Never (optional — both acceptable)

    2. Patch Deployment 'busybox-logger' in namespace 'priority' to use it
       (field: spec.template.spec.priorityClassName)

    3. Do NOT modify other Deployments.

  Read the value first, DON'T hardcode:
    VAL=\$(kubectl get pc critical-user-workload -o jsonpath='{.value}')
    echo \$((VAL - 1))
"

hint_box "priorityClassName lives in spec.template.spec, not spec"
trap_box "globalDefault: true would affect ALL pods cluster-wide — use false"
echo
log_info "When ready: ./run.sh verify 04"
print_elapsed
