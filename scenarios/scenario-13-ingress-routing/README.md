# Scenario 13 — Ingress host/path routing

**Primary environment: Either**

## Objective
Create an Ingress in namespace `echoserver` that routes `example.org/echo` to service `echoserver-service:8080`.

## Traps
- `ingressClassName` is REQUIRED or the Ingress is silently ignored.
- `host` must be BARE — NO `http://` prefix.
- Port in backend is the SERVICE port, not the container's targetPort.

## What setup does
1. Installs ingress-nginx if missing
2. Deploys echoserver backend + service on port 8080

## Verify checks
1. Ingress `echo-ingress` exists in `echoserver`
2. ingressClassName set
3. host = `example.org`
4. path = `/echo`, pathType = `Prefix`
5. backend service name = `echoserver-service`, port = `8080`
6. Ingress ADDRESS populated

## Solution
```bash
kubectl apply -f - <<YAML
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: echo-ingress
  namespace: echoserver
spec:
  ingressClassName: nginx
  rules:
  - host: example.org
    http:
      paths:
      - path: /echo
        pathType: Prefix
        backend:
          service:
            name: echoserver-service
            port:
              number: 8080
YAML
```

## Time: 5 min
