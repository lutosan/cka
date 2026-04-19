# CKA v2 — Environment-Aware Practice Lab (complete, 17 scenarios)

A modular Kubernetes CKA practice system that detects your environment (KodeKloud vs Killercoda, Flannel vs Calico, kubeadm vs k3s, Ubuntu vs Alpine) and degrades gracefully. Each scenario creates ONLY the broken starting state — never the solution.

## All 17 scenarios

| # | Scenario | Primary Env |
|---|----------|-------------|
| 01 | HPA v2 with stabilization window | KodeKloud |
| 02 | Argo CD Helm install without CRDs | KodeKloud |
| 03 | Resource rebalance / Pending pod | Killercoda |
| 04 | PriorityClass below critical | KodeKloud |
| 05 | Node admin — sysctl + kernel modules | Killercoda only |
| 06 | StorageClass default + WaitForFirstConsumer | Either |
| 07 | CRD discovery + kubectl explain | Either |
| 08 | NodePort with selector-mismatch trap | Either |
| 09 | PVC + Released PV reuse | Either |
| 10 | CNI selection for NetworkPolicy enforcement | Killercoda |
| 11 | NGINX TLS 1.3 only via ConfigMap | Either |
| 12 | Sidecar logging with shared emptyDir | Either |
| 13 | Ingress host/path routing | Either |
| 14 | Ingress → Gateway API migration | Either |
| 15 | Least-permissive NetworkPolicy (AND logic) | Killercoda |
| 16 | Taint + toleration scheduling | Either |
| 17 | kube-apiserver recovery (DESTRUCTIVE) | Killercoda only |

## Install on a playground

```bash
# on your laptop:
scp cka-v2.tar.gz student@<playground-ip>:~/

# on the playground:
tar xzf cka-v2.tar.gz
cd cka-v2
./run.sh doctor              # shows your env + which scenarios fit here
```

## Usage

```bash
./run.sh list                show all scenarios + their primary env
./run.sh info <num>          print scenario README (task description)
./run.sh setup <num>         create broken starting state
./run.sh verify <num>        check your solution
./run.sh cleanup <num>       tear down that scenario
./run.sh cleanup-all         tear down every scenario
./run.sh env                 print detected environment
./run.sh doctor              env + per-scenario fit
./run.sh drill               random scenario
```

## Quick reference

- Read `docs/scenario-matrix.md` for what each scenario tests and its #1 trap
- Read `docs/environment-guide.md` for KodeKloud vs Killercoda differences
- Read `docs/troubleshooting-notes.md` when something breaks

## Design principles

1. **Environment-aware**: `lib/detect-env.sh` is the single source of truth. Scenarios that require Calico / apt / static manifests fail fast with clear messages when those aren't available.
2. **Aggressive targeted cleanup**: every `setup.sh` nukes its own prior state before starting, so state doesn't bleed between runs. System namespaces are protected.
3. **Verification is real**: checks use JSONPath, live traffic probes, and file content — not just "does the resource exist".
4. **No solutions in setup**: setup scripts only create the broken state and print the task. You have to actually solve it.

## Tree

```
cka-v2/
├── README.md
├── run.sh
├── lib/
│   ├── common.sh          logging, banners, timer, prereq checks
│   ├── detect-env.sh      K8s distro, OS, CNI, metrics-server, smallest node CPU
│   ├── assert.sh          check_start / assert_eq / assert_jsonpath / assert_endpoint_ok
│   └── cleanup.sh         safe_delete_ns, untaint_all_nodes, remove_helm_release, etc.
├── docs/
│   ├── scenario-matrix.md
│   ├── environment-guide.md
│   └── troubleshooting-notes.md
└── scenarios/
    ├── scenario-01-hpa-v2/
    ├── scenario-02-argocd-helm/
    ├── scenario-03-resource-rebalance/
    ├── scenario-04-priorityclass/
    ├── scenario-05-node-admin/
    ├── scenario-06-storageclass/
    ├── scenario-07-crd-discovery/
    ├── scenario-08-nodeport/
    ├── scenario-09-pv-reuse/
    ├── scenario-10-cni-enforcement/
    ├── scenario-11-nginx-tls13/
    ├── scenario-12-sidecar-logging/
    ├── scenario-13-ingress-routing/
    ├── scenario-14-gateway-api/
    ├── scenario-15-networkpolicy/
    ├── scenario-16-taint-toleration/
    └── scenario-17-apiserver-recovery/
```

Each scenario folder has: `setup.sh`, `verify.sh`, `cleanup.sh`, `README.md`, `manifests/`

## Danger warning: scenario 17

Scenario 17 actually sabotages your control plane. It:
- refuses to run unless you're root on a node with `/etc/kubernetes/manifests`
- asks you to type `break it` to confirm
- backs up the manifest to `/root/kube-apiserver.yaml.ORIGINAL`
- saves the original `--etcd-servers` value to `/root/scenario-17-original-etcd-servers.txt`

Recovery path A: surgical edit. Path B: `mv` the manifest + `kubeadm init phase control-plane apiserver` (the radical regeneration trick). Path B always works.

Run it only on Killercoda, never on a KodeKloud cluster you care about.

## Good luck
