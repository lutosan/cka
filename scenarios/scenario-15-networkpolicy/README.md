# Scenario 15 — Least-permissive frontend→backend NetworkPolicy (AND logic)

**Primary environment: Killercoda** (live enforcement with Calico)
**Partial on: KodeKloud** (structural checks only, Flannel won't enforce)

## Objective
Only pods labeled `app=frontend` in namespace `frontend` may reach pods labeled `app=backend` in namespace `backend`. Everything else blocked.

## Traps
- **AND vs OR depends on HYPHEN placement**:
  - same list item (no extra `-` before podSelector) = AND
  - separate list items (extra `-`) = OR
- namespaceSelector matches by LABELS not names — you MUST label the namespaces first.

## What setup does
1. Creates namespaces `frontend`, `backend`, `other` (UNlabeled — you must label them)
2. Creates 3 test source pods to validate AND logic:
   - `frontend/frontend-app`  (correct ns + correct label)   — must SUCCEED
   - `frontend/frontend-noisy` (correct ns, WRONG label)     — must FAIL
   - `other/attacker`         (WRONG ns, correct label)      — must FAIL
3. Creates target pod and Service in `backend`

## Verify checks (live traffic)
1. Namespaces labeled
2. ≥1 NetworkPolicy exists in backend
3. ALLOWED: frontend/frontend-app → backend:80 succeeds
4. BLOCKED: frontend/frontend-noisy → backend:80 fails
5. BLOCKED: other/attacker → backend:80 fails

## Solution
```bash
kubectl label namespace frontend name=frontend
kubectl label namespace backend  name=backend

kubectl apply -f - <<YAML
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-frontend-to-backend
  namespace: backend
spec:
  podSelector:
    matchLabels:
      app: backend
  policyTypes: [Ingress]
  ingress:
  - from:
    - namespaceSelector:       # SAME list item
        matchLabels: {name: frontend}
      podSelector:             # as namespaceSelector = AND
        matchLabels: {app: frontend}
YAML
```

## Time: 7 min
