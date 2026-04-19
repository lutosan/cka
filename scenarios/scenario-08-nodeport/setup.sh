#!/usr/bin/env bash
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/cleanup.sh"
require_cluster
banner "Scenario 08 — NodePort"

log_step "Cleanup prior state"
safe_delete_ns relative
for i in {1..15}; do kubectl get ns relative >/dev/null 2>&1 || break; sleep 2; done
kubectl create namespace relative >/dev/null

log_step "Creating Deployment with TRICKY labels (application+tier, NOT app)"
cat <<'YAML' | kubectl apply -n relative -f - >/dev/null
apiVersion: apps/v1
kind: Deployment
metadata:
  name: notepad
spec:
  replicas: 2
  selector:
    matchLabels:
      application: notepad-web
      tier: frontend
  template:
    metadata:
      labels:
        application: notepad-web
        tier: frontend
    spec:
      containers:
      - name: nginx
        image: nginx:stable-alpine
        ports:
        - containerPort: 80
          protocol: TCP
YAML

kubectl wait --for=condition=ready pod -n relative -l application=notepad-web --timeout=60s >/dev/null 2>&1 || log_warn "pods slow"
kubectl get pods -n relative --show-labels

task_box "
  Expose Deployment 'notepad' in namespace 'relative' as a NodePort Service.

  Requirements:
    name:         notepad
    type:         NodePort
    port:         80
    targetPort:   80
    endpoints:    must be populated (pod IPs, not <none>)

  TRAP WARNING:
    Pod labels are 'application: notepad-web' + 'tier: frontend' — NOT 'app: notepad'.
    Writing YAML with selector 'app: notepad' will create a service with NO endpoints.

  Easiest path (reads deployment selector automatically):
    kubectl expose deployment notepad -n relative \\
      --type=NodePort --port=80 --target-port=80 --name=notepad
"

hint_box "kubectl get pods -n relative --show-labels  — always check labels BEFORE writing YAML"
trap_box "Service with wrong selector: apply succeeds but Endpoints = <none>"
echo
log_info "When ready: ./run.sh verify 08"
print_elapsed
