# Scenario 09 — PVC + Released PV Reuse (MariaDB recovery)

**Primary environment: Either**  (uses hostPath — safe everywhere)

## Objective

A PersistentVolume `mariadb-pv` with `reclaimPolicy: Retain` exists but is in **Released** state (an old PVC was deleted). The MariaDB Deployment needs to reuse the same volume to keep its data.

Your tasks:
1. Make the PV `Available` again by clearing its `claimRef`
2. Create a PVC in namespace `mariadb` that statically binds to this PV
3. Create a Deployment referencing the PVC

## Traps
- Simply creating a PVC does NOT rebind to a Released PV — `claimRef` is the lock.
- Must use `storageClassName: ""` (empty string) in the PVC to signal static binding (otherwise it tries dynamic provisioning).
- PVC `accessModes` and `storage` request MUST match the PV exactly (or PVC ≤ PV capacity for storage).
- Deployment `spec.template.spec.volumes[].persistentVolumeClaim.claimName` is where the PVC name goes.

## What setup does
1. Cleans namespace `mariadb` and PV `mariadb-pv`
2. Creates a hostPath PV with `reclaimPolicy: Retain` + a populated `claimRef` pointing to a nonexistent PVC (simulates Released state cleanly)
3. Verifies PV is in `Released`

## What verify checks
1. PVC `mariadb-pvc` exists in `mariadb`, status = `Bound`
2. PV `mariadb-pv` status = `Bound` (same one, not a new auto-created PV)
3. PVC's `storageClassName` is `""` (empty string — static binding)
4. Deployment `mariadb` has `volumes[0].persistentVolumeClaim.claimName = mariadb-pvc`
5. MariaDB pod is Running

## Recommended path
```bash
# Step 1: make PV available again — clear claimRef
kubectl patch pv mariadb-pv -p '{"spec":{"claimRef":null}}'
kubectl get pv mariadb-pv   # should show Available

# Step 2: create PVC with storageClassName: ""
cat <<YAML | kubectl apply -f -
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: mariadb-pvc
  namespace: mariadb
spec:
  accessModes: [ReadWriteOnce]
  storageClassName: ""
  resources:
    requests:
      storage: 250Mi
YAML

# Step 3: create Deployment referencing the PVC (manifests/deployment.yaml)
kubectl apply -n mariadb -f manifests/deployment.yaml
```

## Time budget: 7 min
