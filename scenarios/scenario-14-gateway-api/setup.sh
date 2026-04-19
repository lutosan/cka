#!/usr/bin/env bash
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/detect-env.sh"
source "$SCRIPT_DIR/../../lib/cleanup.sh"
require_cluster
detect_env
banner "Scenario 14 — Gateway API migration"

NS=gateway-migrate

if [ "$ENV_GATEWAY_API" != "yes" ]; then
    log_step "Installing Gateway API v1.0.0 CRDs"
    kubectl apply -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.0.0/standard-install.yaml >/dev/null
    sleep 5
fi

if ! kubectl get gatewayclass nginx >/dev/null 2>&1; then
    log_step "Creating placeholder GatewayClass 'nginx'"
    cat <<'YAML' | kubectl apply -f - >/dev/null
apiVersion: gateway.networking.k8s.io/v1
kind: GatewayClass
metadata:
  name: nginx
spec:
  controllerName: k8s.io/ingress-nginx
YAML
fi

safe_delete_ns $NS
for i in {1..15}; do kubectl get ns $NS >/dev/null 2>&1 || break; sleep 2; done
kubectl create namespace $NS >/dev/null

log_step "Creating backend + original Ingress (to replicate with Gateway API)"
cat <<'YAML' | kubectl apply -n gateway-migrate -f - >/dev/null
apiVersion: apps/v1
kind: Deployment
metadata: {name: web}
spec:
  replicas: 2
  selector: {matchLabels: {app: web}}
  template:
    metadata: {labels: {app: web}}
    spec:
      containers:
      - name: web
        image: nginx:stable-alpine
        ports: [{containerPort: 80}]
---
apiVersion: v1
kind: Service
metadata: {name: web-service}
spec:
  selector: {app: web}
  ports: [{port: 80, targetPort: 80}]
---
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata: {name: web}
spec:
  ingressClassName: nginx
  rules:
  - host: example.com
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: web-service
            port: {number: 80}
YAML

task_box "
  Original Ingress 'web' routes example.com/ → web-service:80.
  Recreate the SAME behavior using Gateway API:

  1. Gateway 'web-gateway' in $NS:
       gatewayClassName: nginx
       listeners[0]:
         name: http
         port: 80
         protocol: HTTP
         hostname: example.com   (optional)

  2. HTTPRoute 'web-route' in $NS:
       parentRefs[0].name: web-gateway
       hostnames: [example.com]
       rules[0].matches[0].path.type: PathPrefix
       rules[0].matches[0].path.value: /
       rules[0].backendRefs[0]: name=web-service, port=80

  Keep the original Ingress in place — we compare the two.
"

hint_box "apiVersion: gateway.networking.k8s.io/v1 for both Gateway and HTTPRoute"
trap_box "Routing rules go in HTTPRoute ONLY — Gateway is just listener+TLS"
echo
log_info "When ready: ./run.sh verify 14"
print_elapsed
