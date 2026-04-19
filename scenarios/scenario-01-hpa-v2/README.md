# Scenario 01 — HPA v2 with Downscale Stabilization

**Primary environment: KodeKloud**
Fallback: Killercoda (setup will install metrics-server if missing)

## Objective

Create a HorizontalPodAutoscaler for the provided Deployment that:

- Targets **50% CPU utilization**
- minReplicas **1**, maxReplicas **4**
- `apiVersion: autoscaling/v2`
- Has a `behavior.scaleDown.stabilizationWindowSeconds: 30`

## What the setup does

1. Cleans up any prior `autoscale` namespace and stray HPAs
2. Installs `metrics-server` if missing (with the `--kubelet-insecure-tls` flag needed for lab environments)
3. Creates namespace `autoscale` + Deployment `apache-server` with proper **CPU requests** (required for HPA to calculate utilization — without a request, HPA shows `<unknown>/50%`)

## Traps built in

- Pure `kubectl autoscale` alone produces `autoscaling/v1` and CANNOT carry a `behavior` block. You MUST edit the YAML to add it.
- If you forget to specify namespace, your HPA ends up in `default`.
- metrics-server sometimes takes 30–60s to produce metrics on a fresh install.

## What verify checks

1. HPA `apache-server` exists in namespace `autoscale`
2. `apiVersion` is `autoscaling/v2`
3. `spec.scaleTargetRef.name` = `apache-server`
4. `minReplicas=1`, `maxReplicas=4`
5. `metrics[0].resource.name = cpu`
6. `metrics[0].resource.target.averageUtilization = 50`
7. `behavior.scaleDown.stabilizationWindowSeconds = 30`

## Recommended solution path

```bash
kubectl autoscale deployment apache-server -n autoscale \
  --cpu-percent=50 --min=1 --max=4 \
  --dry-run=client -o yaml > /tmp/hpa.yaml

# edit /tmp/hpa.yaml: change apiVersion to autoscaling/v2 and add:
# spec:
#   behavior:
#     scaleDown:
#       stabilizationWindowSeconds: 30

kubectl apply -f /tmp/hpa.yaml
```

## Time budget

5 minutes.
