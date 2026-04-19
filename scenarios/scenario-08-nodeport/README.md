# Scenario 08 — NodePort With Selector Mismatch Trap

**Primary environment: Either**

## Objective

Deployment `notepad` in namespace `relative` already exists. Expose it as a NodePort Service.

## Traps
- The pod labels are NOT `app: notepad` — they are `application: notepad-web` plus `tier: frontend`.
  If you write Service YAML from scratch with selector `app: notepad`, the Service has NO endpoints and traffic fails silently.
- `kubectl expose deployment` reads the selector FROM THE DEPLOYMENT automatically — fastest safe method.
- `containerPort` must be declared in the pod for full HTTP to work.
- nodePort must be in 30000–32767 range.

## What setup does
1. Cleans namespace `relative`
2. Creates Deployment `notepad` with tricky labels `application=notepad-web, tier=frontend`
3. Waits for pods Ready

## What verify checks
1. Service `notepad` exists in `relative`
2. type = NodePort
3. port = 80, targetPort = 80
4. nodePort in range 30000–32767
5. Endpoints populated (pod IPs, not `<none>`) — THE real proof

## Recommended path
```bash
# ALWAYS check pod labels first
kubectl get pods -n relative --show-labels

# fastest correct solution:
kubectl expose deployment notepad -n relative \
  --type=NodePort --port=80 --target-port=80 --name=notepad

# verify:
kubectl get endpoints notepad -n relative
```

## Time budget: 4 min
