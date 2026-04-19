# Scenario 04 — PriorityClass Below Critical + Patch Deployment

**Primary environment: KodeKloud**  Fallback: Killercoda

## Objective
A PriorityClass named `critical-user-workload` already exists. Create a new PriorityClass with a value of exactly **one less** than that, then patch an existing Deployment to use it.

## Traps
- NEVER hardcode the value. You must read the existing critical class value first.
- `globalDefault: true` affects ALL pods cluster-wide — must be `false` here.
- The patch path is `spec.template.spec.priorityClassName`, not `spec.priorityClassName`.
- Do NOT modify any other deployments.

## What setup does
1. Cleans prior state (namespace `priority`, any prior `high-priority-user-workload` class)
2. Creates a pre-existing PriorityClass `critical-user-workload` with value 1000000
3. Creates Deployment `busybox-logger` in namespace `priority` without any priorityClassName

## What verify checks
1. PriorityClass `high-priority-user-workload` exists
2. Value = 999999 (exactly one less than critical)
3. `globalDefault: false`
4. Deployment `busybox-logger` has `priorityClassName: high-priority-user-workload`
5. Pods are Running with correct priority shown in `kubectl describe pod`

## Recommended path
```bash
# read the existing value
VAL=$(kubectl get pc critical-user-workload -o jsonpath='{.value}')
NEW=$((VAL - 1))

cat <<YAML | kubectl apply -f -
apiVersion: scheduling.k8s.io/v1
kind: PriorityClass
metadata:
  name: high-priority-user-workload
value: $NEW
globalDefault: false
YAML

kubectl patch deployment busybox-logger -n priority \
  -p '{"spec":{"template":{"spec":{"priorityClassName":"high-priority-user-workload"}}}}'
```

## Time budget: 5 min
