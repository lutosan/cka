# Scenario 07 — CRD Discovery + kubectl explain

**Primary environment: Either**

## Objective

Some CRDs belonging to group `cert-manager.io` have been installed on the cluster. Without deploying the full cert-manager operator, your tasks:

### Task A
Save the list of all `cert-manager.io` CRDs to `/root/resources.yaml`.

### Task B
Use `kubectl explain` to investigate the `Certificate.spec.subject` field. Save the raw output to `/root/subject.yaml`.

## Traps
- The `>` redirect is REQUIRED — just printing to screen is not enough.
- `kubectl explain` uses dot notation and is case-sensitive.
- Ownership: the files must be readable (use `/root/` when running as root, or `/home/<user>/` when not).

## What setup does
1. Installs ONLY the cert-manager CRDs (not the operator) using the official upstream manifest, filtered to CRDs
2. Removes any prior `/root/resources.yaml` or `/root/subject.yaml` so you have a clean slate

## What verify checks
1. Exactly one of: `/root/resources.yaml` OR `/home/$USER/resources.yaml` exists
2. That file contains references to cert-manager.io CRDs (e.g. `certificates.cert-manager.io`)
3. The subject file exists and contains text from kubectl explain output (e.g. the word FIELDS or DESCRIPTION)

## Recommended path
```bash
# Task A: save CRD list
kubectl get crd | grep cert-manager.io > /root/resources.yaml
# Task B: explain the subject field
kubectl explain certificate.spec.subject > /root/subject.yaml
```

## Time budget: 4 min
