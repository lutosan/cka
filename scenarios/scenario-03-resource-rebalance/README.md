# Scenario 03 — Resource Rebalance / Pending Pod

**Primary environment: Killercoda**
Why Killercoda primary: nodes are small (~2 CPUs), so realistic pressure is easy to create. On KodeKloud the nodes are often so large that forcing a Pending pod requires artificially huge requests.

Fallback: KodeKloud — setup auto-detects smallest node CPU and scales the oversized request proportionally.

## Objective

A Deployment named `wordpress` in namespace `wordpress` has **3 replicas** but not all are Running — the scheduler cannot fit them due to oversized CPU requests on both the initContainer and the main container.

Your task:
1. Diagnose why pods are Pending
2. Scale the deployment to 0
3. Edit the Deployment to reduce `resources.requests.cpu` and `resources.requests.memory` so all 3 replicas fit
4. Keep `initContainer` and main container resource requests **aligned** (same value) — this is a task constraint often tested
5. Scale back to 3
6. All 3 pods must be Running

## Traps built in

- **Limits do not affect scheduling** — only requests do. Lowering limits only is a dead end.
- **Init containers use max() across them**, regular containers use sum() across them; for this scenario both are aligned, so the effective value equals one container's request.
- If you edit the live pods instead of the Deployment template, the scheduler won't replace them with smaller versions. Scale to 0, edit, scale back.

## What setup does

1. Cleans namespace `wordpress`
2. Detects smallest node CPU and makes `cpu: "90%-of-node"` as the initial oversized request
3. Applies Deployment with 3 replicas + initContainer + main container, both requesting the oversized amount
4. Waits long enough for some to be Running and at least one Pending

## What verify checks

1. Deployment `wordpress` exists with `spec.replicas: 3`
2. All 3 pods are Running
3. `initContainer.requests.cpu` equals `main.requests.cpu` (task constraint: aligned)
4. `initContainer.requests.memory` equals `main.requests.memory`
5. Main container has limits set (sanity)

## Time budget

7 minutes.
