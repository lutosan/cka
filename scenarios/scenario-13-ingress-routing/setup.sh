#!/usr/bin/env bash
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/detect-env.sh"
source "$SCRIPT_DIR/../../lib/cleanup.sh"
require_cluster
detect_env
banner "Scenario 13 — Ingress routing"

if [ "$ENV_INGRESS_NGINX" != "yes" ]; then
    log_warn "installing ingress-nginx controller"
    kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.10.0/deploy/static/provider/baremetal/deploy.yaml >/dev/null
    kubectl wait --namespace ingress-nginx --for=condition=available --timeout=120s deployment/ingress-nginx-controller >/dev/null 2>&1 || log_warn "slow"
fi

safe_delete_ns echoserver
for i in {1..15}; do kubectl get ns echoserver >/dev/null 2>&1 || break; sleep 2; done
kubectl create namespace echoserver >/dev/null

cat <<'YAML' | kubectl apply -n echoserver -f - >/dev/null
apiVersion: apps/v1
kind: Deployment
metadata: {name: echoserver}
spec:
  replicas: 2
  selector: {matchLabels: {app: echoserver}}
  template:
    metadata: {labels: {app: echoserver}}
    spec:
      containers:
      - name: echoserver
        image: ealen/echo-server:latest
        ports: [{containerPort: 80}]
        env: [{name: PORT, value: "80"}]
---
apiVersion: v1
kind: Service
metadata: {name: echoserver-service}
spec:
  selector: {app: echoserver}
  ports: [{port: 8080, targetPort: 80}]
YAML

kubectl wait --for=condition=ready pod -n echoserver -l app=echoserver --timeout=60s >/dev/null 2>&1 || log_warn "slow"

ic=$(kubectl get ingressclass -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)

task_box "
  Create an Ingress in namespace 'echoserver':
    name:             echo-ingress
    ingressClassName: ${ic:-nginx}
    host:             example.org     (BARE — no http://)
    path:             /echo
    pathType:         Prefix
    backend:          echoserver-service on port 8080

  After apply:
    kubectl get ingress -n echoserver    # ADDRESS should populate
    curl -H 'Host: example.org' http://<ingress-ip>/echo  → 200 OK
"
trap_box "No ingressClassName = Ingress silently ignored with no error"
echo
log_info "When ready: ./run.sh verify 13"
print_elapsed
