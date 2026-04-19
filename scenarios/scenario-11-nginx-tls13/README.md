# Scenario 11 — NGINX TLS 1.3 only via ConfigMap

**Primary environment: Either**

## Objective
Configure the NGINX ingress controller to accept ONLY TLS 1.3. TLS 1.2 must fail.

## Traps
- Key is `ssl-protocols` (HYPHEN). Underscore is wrong.
- Value must be exactly `"TLSv1.3"` — lowercase v, uppercase TLS.
- The NGINX controller watches its ConfigMap and auto-reloads — no pod restart needed.

## What setup does
1. Installs ingress-nginx baremetal manifest if missing
2. Removes any prior `ssl-protocols` key from the ConfigMap

## What verify checks
1. The NGINX ConfigMap exists
2. `data.ssl-protocols` exists (rejects underscore variant)
3. Value = exactly `TLSv1.3`
4. Controller Deployment is healthy
5. Controller logs show recent reload

## Solution path
```bash
kubectl patch cm ingress-nginx-controller -n ingress-nginx --type merge \
  -p '{"data":{"ssl-protocols":"TLSv1.3"}}'
```

## Time budget: 4 min
