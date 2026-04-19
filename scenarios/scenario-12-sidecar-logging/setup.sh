#!/usr/bin/env bash
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/cleanup.sh"
require_cluster
banner "Scenario 12 — Sidecar logging"

log_step "Cleanup prior state"
safe_delete_ns app-logs
for i in {1..15}; do kubectl get ns app-logs >/dev/null 2>&1 || break; sleep 2; done
kubectl create namespace app-logs >/dev/null

log_step "Creating base Deployment 'app' (single container, no sidecar yet)"
cat <<'YAML' | kubectl apply -n app-logs -f - >/dev/null
apiVersion: apps/v1
kind: Deployment
metadata:
  name: app
spec:
  replicas: 1
  selector:
    matchLabels: {app: app}
  template:
    metadata:
      labels: {app: app}
    spec:
      containers:
      - name: app
        image: busybox:stable
        command: ["/bin/sh","-c"]
        args:
        - |
          mkdir -p /var/log/app
          while true; do
            echo "$(date) app entry" >> /var/log/app/app.log
            sleep 3
          done
YAML

kubectl rollout status deploy/app -n app-logs --timeout=60s >/dev/null 2>&1 || true

task_box "
  Deployment 'app' writes logs to /var/log/app/app.log but nothing is tailing them.

  Your task:
    1. Add a pod-level emptyDir volume named 'log-volume'
    2. Mount it in BOTH containers at /var/log/app
    3. Add a sidecar container named 'log-sidecar' running: tail -F /var/log/app/app.log
       (image: busybox:stable)

  After your edit, pods should be 2/2 Ready and:
    kubectl logs -n app-logs <pod> -c log-sidecar
  should show the app entries.
"
trap_box "tail -f (lowercase f) crash-loops if file is missing. Use -F (uppercase)."
hint_box "emptyDir goes under spec.template.spec.volumes — NOT inside a container"
echo
log_info "When ready: ./run.sh verify 12"
print_elapsed
