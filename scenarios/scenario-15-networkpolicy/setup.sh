#!/usr/bin/env bash
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/detect-env.sh"
source "$SCRIPT_DIR/../../lib/cleanup.sh"
require_cluster
detect_env
banner "Scenario 15 — NetworkPolicy AND logic"

warn_policy_enforcement

safe_delete_ns frontend backend other
for i in {1..15}; do kubectl get ns frontend >/dev/null 2>&1 || break; sleep 2; done

kubectl create namespace frontend >/dev/null
kubectl create namespace backend >/dev/null
kubectl create namespace other >/dev/null

cat <<'YAML' | kubectl apply -f - >/dev/null
apiVersion: v1
kind: Pod
metadata: {name: frontend-app, namespace: frontend, labels: {app: frontend}}
spec:
  containers: [{name: c, image: curlimages/curl:latest, command: ["sleep","3600"]}]
---
apiVersion: v1
kind: Pod
metadata: {name: frontend-noisy, namespace: frontend, labels: {app: other}}
spec:
  containers: [{name: c, image: curlimages/curl:latest, command: ["sleep","3600"]}]
---
apiVersion: v1
kind: Pod
metadata: {name: backend-api, namespace: backend, labels: {app: backend}}
spec:
  containers: [{name: web, image: nginx:stable-alpine, ports: [{containerPort: 80}]}]
---
apiVersion: v1
kind: Service
metadata: {name: backend, namespace: backend}
spec:
  selector: {app: backend}
  ports: [{port: 80, targetPort: 80}]
---
apiVersion: v1
kind: Pod
metadata: {name: attacker, namespace: other, labels: {app: frontend}}
spec:
  containers: [{name: c, image: curlimages/curl:latest, command: ["sleep","3600"]}]
YAML

kubectl wait --for=condition=ready pod -n frontend frontend-app frontend-noisy --timeout=60s >/dev/null 2>&1 || log_warn "slow"
kubectl wait --for=condition=ready pod -n backend backend-api --timeout=60s >/dev/null 2>&1 || log_warn "slow"
kubectl wait --for=condition=ready pod -n other attacker --timeout=60s >/dev/null 2>&1 || log_warn "slow"

task_box "
  Goal: ONLY pods labeled app=frontend INSIDE namespace 'frontend' may reach backend pods.

  Three test sources to satisfy:
    frontend/frontend-app   (app=frontend in frontend ns)  → ALLOW
    frontend/frontend-noisy (app=other in frontend ns)     → DENY
    other/attacker          (app=frontend but wrong ns)    → DENY

  Steps:
    1. kubectl label namespace frontend name=frontend
    2. kubectl label namespace backend name=backend
    3. Apply NetworkPolicy in 'backend' with AND logic:
         namespaceSelector + podSelector in SAME - from list item.
"
trap_box "Extra hyphen before podSelector creates OR logic — attacker in 'other' would pass through"
echo
log_info "When ready: ./run.sh verify 15"
print_elapsed
