# Scenario 16 — Taint + Toleration

**Primary environment: Either**

## Objective
A Deployment's pods are stuck Pending because a node was tainted. Add the correct toleration to the Deployment so pods schedule onto the tainted node.

## Traps
- Toleration must match taint EXACTLY on key, value, and effect.
- `operator: Equal` requires `value` field. `operator: Exists` does not.
- Edit the Deployment (`spec.template.spec.tolerations`), NOT the Pod.

## What setup does
1. Taints the first worker node with `environment=prod:NoSchedule`
2. Creates namespace `prod-app` + Deployment with nodeSelector forcing it onto that node
3. Pods go Pending due to the taint

## What verify checks
1. Deployment `prod-worker` exists
2. At least one toleration matches the taint (key=environment, effect=NoSchedule)
3. Pods are Running
4. Pod is actually scheduled on the tainted node

## Recommended path
```bash
# check the taint
kubectl describe node <node> | grep Taints

# add toleration to deployment
kubectl patch deployment prod-worker -n prod-app --type merge -p '{
  "spec":{"template":{"spec":{"tolerations":[
    {"key":"environment","operator":"Equal","value":"prod","effect":"NoSchedule"}
  ]}}}
}'
```

## Time: 5 min
