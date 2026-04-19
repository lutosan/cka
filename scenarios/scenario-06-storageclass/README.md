# Scenario 06 — StorageClass Default + WaitForFirstConsumer

**Primary environment: Either** (KodeKloud or Killercoda)

## Objective

Create a new StorageClass named `storage-class` that:
- Is marked as the cluster **default**
- Uses `volumeBindingMode: WaitForFirstConsumer`
- Uses `reclaimPolicy: Delete`
- Uses a safe provisioner that exists in the cluster

If another class is already default, you must **remove its default annotation** first (two defaults cause ambiguous PVC binding).

## Traps
- The annotation VALUE must be the **string** `"true"` (in quotes). Boolean `true` doesn't work.
- The annotation KEY is `storageclass.kubernetes.io/is-default-class`.
- If another SC is default, you need to remove its annotation → otherwise two defaults exist.
- `provisioner` name must exactly match one that exists, or PVCs stay Pending forever.

## What setup does
1. Removes any prior `storage-class` SC
2. Ensures there is at most one pre-existing default SC (keeps whatever cluster has)
3. Prints which provisioners appear to be available

## What verify checks
1. StorageClass `storage-class` exists
2. Annotation `is-default-class = "true"`
3. `volumeBindingMode = WaitForFirstConsumer`
4. `reclaimPolicy = Delete`
5. Exactly ONE StorageClass is marked as default (not multiple)

## Recommended path
```bash
# if another SC is already default, remove its annotation first
kubectl get sc
OLD=$(kubectl get sc -o jsonpath='{range .items[?(@.metadata.annotations.storageclass\.kubernetes\.io/is-default-class=="true")]}{.metadata.name}{"\n"}{end}')
for s in $OLD; do
  kubectl patch sc "$s" -p '{"metadata":{"annotations":{"storageclass.kubernetes.io/is-default-class":"false"}}}'
done

# create the new one (use any provisioner actually available — rancher.io/local-path is common)
cat <<YAML | kubectl apply -f -
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: storage-class
  annotations:
    storageclass.kubernetes.io/is-default-class: "true"
provisioner: rancher.io/local-path
volumeBindingMode: WaitForFirstConsumer
reclaimPolicy: Delete
YAML
```

## Time budget: 4 min
