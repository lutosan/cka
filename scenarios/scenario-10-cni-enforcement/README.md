# Scenario 10 — CNI Selection for NetworkPolicy Enforcement

**Primary environment: Killercoda** (Calico install works cleanly)
**Degraded on: KodeKloud** (verify does structural-only checks + warns)

## Objective
A default-deny NetworkPolicy has been applied in namespace `policy-test-dst`. Confirm whether the cluster's CNI actually enforces it. If not (Flannel detected), your task is to install Calico so the policy takes effect.

## Traps
- Flannel accepts NetworkPolicy objects silently — no error, no enforcement.
- Calico manifest needs CALICO_IPV4POOL_CIDR to match `--pod-network-cidr` used by kubeadm (mismatch = broken pod networking).
- A new install takes 60-120s before all calico-node pods are Ready.

## What setup does
1. Creates `policy-test-src` and `policy-test-dst` with attacker/target pods
2. Applies a default-deny NetworkPolicy in `policy-test-dst`
3. Detects current CNI and runs a connectivity test to classify state as enforced / not-enforced

## What verify checks
1. NetworkPolicy exists
2. A policy-enforcing CNI is present (calico/cilium/weave)
3. All nodes Ready
4. Live: attacker in `policy-test-src` CANNOT reach target.policy-test-dst.svc

## Solution path (if Flannel detected)
```bash
kubectl apply -f https://raw.githubusercontent.com/projectcalico/calico/v3.27.0/manifests/calico.yaml
kubectl rollout status daemonset calico-node -n kube-system
# wait for nodes Ready, retry connectivity test
```

## Time budget: 8 min
