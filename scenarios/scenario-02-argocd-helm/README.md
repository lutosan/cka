# Scenario 02 — Argo CD Helm Install Without CRDs

**Primary environment: KodeKloud**
Fallback: Killercoda (fine either way)

## Objective

Install Argo CD via the official Helm chart with these constraints:

- Chart: `argo/argo-cd`, version **7.7.3**
- Namespace: `argocd` (create it)
- CRDs must NOT be installed (managed elsewhere by platform team)
- Release name: `argocd`

## Traps built in

- The chart moved CRDs from `/crds` into `/templates` at version 5.2.0+. That means `--skip-crds` (which only excludes files in `/crds`) still installs CRDs for this chart unless you also set `--set crds.install=false`. Both approaches are acceptable; pick one and be consistent.
- `helm template` does NOT contact the cluster → you must `kubectl create namespace argocd` first
- `--namespace` must appear on BOTH `helm template` AND `kubectl apply` for resources to land in the right place

## What setup does

1. Aggressive cleanup: deletes any `argocd` namespace, removes any `argoproj.io` CRDs from previous runs, uninstalls any existing Helm release named `argocd`
2. Installs Helm if missing (curl-based installer)
3. Adds the `argo` Helm repo and runs `helm repo update`
4. Leaves you with a clean slate

## What verify checks

1. Namespace `argocd` exists
2. **No** `argoproj.io` CRDs present (this is THE definitive check)
3. Deployment `argocd-server` exists in `argocd`
4. At least 3 Argo CD pods are present
5. `argocd-server` pod reaches Running state

## Recommended solution path

Approach A — `helm template --skip-crds` pipe (works; the Argo CD chart keeps some CRDs in /crds and skip-crds excludes them):
```bash
kubectl create namespace argocd
helm template argocd argo/argo-cd \
  --version 7.7.3 \
  --namespace argocd \
  --skip-crds \
  | kubectl apply -n argocd -f -
```

Approach B — using the chart's `crds.install` value (most explicit for this chart since CRDs live in /templates):
```bash
kubectl create namespace argocd
helm install argocd argo/argo-cd \
  --version 7.7.3 \
  --namespace argocd \
  --set crds.install=false
```

Approach B is the canonical way for Argo CD specifically.

## Time budget

5 minutes.
