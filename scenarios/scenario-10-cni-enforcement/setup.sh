#!/usr/bin/env bash
set -eo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/detect-env.sh"
source "$SCRIPT_DIR/../../lib/cleanup.sh"
require_cluster
detect_env
banner "Scenario 10 — CNI enforcement"

log_step "Cleanup prior state"
safe_delete_ns policy-test-src policy-test-dst
for i in {1..15}; do kubectl get ns policy-test-src >/dev/null 2>&1 || break; sleep 2; done

kubectl create namespace policy-test-src >/dev/null
kubectl create namespace policy-test-dst >/dev/null

log_step "Creating attacker pod and target service"
cat <<'YAML' | kubectl apply -f - >/dev/null
apiVersion: v1
kind: Pod
metadata:
  name: attacker
  namespace: policy-test-src
  labels: {role: attacker}
spec:
  containers:
  - name: c
    image: curlimages/curl:latest
    command: ["sleep","3600"]
---
apiVersion: v1
kind: Pod
metadata:
  name: target
  namespace: policy-test-dst
  labels: {role: target}
spec:
  containers:
  - name: web
    image: nginx:stable-alpine
    ports: [{containerPort: 80}]
---
apiVersion: v1
kind: Service
metadata:
  name: target
  namespace: policy-test-dst
spec:
  selector: {role: target}
  ports: [{port: 80, targetPort: 80}]
YAML

kubectl wait --for=condition=ready pod -n policy-test-src attacker --timeout=60s >/dev/null 2>&1 || log_warn "attacker slow"
kubectl wait --for=condition=ready pod -n policy-test-dst target --timeout=60s >/dev/null 2>&1 || log_warn "target slow"

log_step "Applying default-deny NetworkPolicy in policy-test-dst"
cat <<'YAML' | kubectl apply -f - >/dev/null
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: default-deny-ingress
  namespace: policy-test-dst
spec:
  podSelector: {}
  policyTypes: [Ingress]
YAML

log_env "Detected CNI: $ENV_CNI   Enforces policy: $ENV_ENFORCES_POLICY"

log_step "Probing enforcement"
set +e
result=$(kubectl exec -n policy-test-src attacker -- curl -sS --max-time 4 http://target.policy-test-dst.svc.cluster.local 2>&1)
rc=$?
set -e

if [ $rc -ne 0 ] && ! echo "$result" | grep -qi 'welcome to nginx'; then
    log_ok "Traffic appears BLOCKED — CNI enforces NetworkPolicy already (scenario may already pass)"
else
    log_warn "Traffic reached target despite default-deny — CNI does NOT enforce policy"
    log_warn "Detected CNI: $ENV_CNI"
fi

task_box "
  NetworkPolicy 'default-deny-ingress' exists in policy-test-dst.
  Confirm it is actually enforced. If not:

    Install Calico:
      kubectl apply -f https://raw.githubusercontent.com/projectcalico/calico/v3.27.0/manifests/calico.yaml
      kubectl rollout status daemonset calico-node -n kube-system

  Verify will run a LIVE connectivity test from attacker to target.
  Traffic must be blocked.
"

hint_box "KodeKloud with Flannel = cannot swap CNI cleanly. Use Killercoda for live enforcement tests."
trap_box "Applying a NetworkPolicy on a non-enforcing CNI succeeds silently — no error"
echo
log_info "When ready: ./run.sh verify 10"
print_elapsed
