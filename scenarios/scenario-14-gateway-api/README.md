# Scenario 14 — Ingress to Gateway API migration

**Primary environment: Either** (setup installs Gateway API CRDs if missing)

## Objective
An Ingress `web` already exists. Recreate the same behavior using Gateway API v1 objects: a Gateway + an HTTPRoute.

## Traps
- Routing rules go in **HTTPRoute**, NOT in Gateway. Gateway = infrastructure (listener + TLS).
- HTTPRoute.parentRefs links to the Gateway by name. Wrong name = HTTPRoute is orphaned.
- Gateway API CRDs must exist (kubectl get crd | grep gateway.networking.k8s.io)

## What setup does
1. Installs Gateway API v1.0.0 standard CRDs if missing
2. Creates a placeholder `nginx` GatewayClass (for validation purposes only; a real controller may not be present)
3. Deploys backend + service + the original Ingress

## Verify checks (12 checks)
Gateway: exists, gatewayClassName set, listener port 80, protocol HTTP.
HTTPRoute: exists, parentRefs → Gateway, hostname example.com, path / PathPrefix, backendRefs web-service:80.

## Solution
See README in the scenario folder for full YAML.

## Time: 8 min
