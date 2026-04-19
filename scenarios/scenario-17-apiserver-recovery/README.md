# Scenario 17 — kube-apiserver Recovery (DESTRUCTIVE)

**Primary environment: Killercoda ONLY**
**Requires:** root on control plane, /etc/kubernetes/manifests (kubeadm-style)
**DO NOT run on KodeKloud main drill cluster** — it either won't work or will break your session.

## Objective
The kube-apiserver manifest has been sabotaged: `--etcd-servers` now points to an unreachable IP. The API server is down. Recover the cluster.

## Two valid recovery paths

### A — Surgical edit
```bash
vi /etc/kubernetes/manifests/kube-apiserver.yaml
# change --etcd-servers back to the correct IP (see the backup at /root/)
# kubelet auto-restarts apiserver within ~30s
```

### B — Radical regeneration (the silver bullet)
```bash
mv /etc/kubernetes/manifests/kube-apiserver.yaml /tmp/sabotaged.yaml
kubeadm init phase control-plane apiserver
# generates a fresh correct manifest from the kubeadm-config ConfigMap
```

Path B ALWAYS works — kubeadm reads the cluster config from the `kubeadm-config` ConfigMap in kube-system and writes the manifest fresh.

## What setup does (WARNING: breaks control plane)
1. Requires root + static manifests (refuses otherwise)
2. Asks you to type `break it` to confirm
3. Backs up `/etc/kubernetes/manifests/kube-apiserver.yaml` → `/root/kube-apiserver.yaml.ORIGINAL`
4. Saves the ORIGINAL `--etcd-servers` value → `/root/scenario-17-original-etcd-servers.txt`
5. Inserts marker comment `# SCENARIO-17-SABOTAGE` and rewrites `--etcd-servers` to `https://192.0.2.99:2379` (RFC 5737 TEST-NET-1, guaranteed unreachable)
6. Waits for kubelet to detect the manifest change and apiserver to go down

## What verify checks
1. Manifest file exists
2. No `192.0.2.99` sabotage IP remains
3. An `--etcd-servers` flag with valid-looking IP is present
4. `crictl ps` shows kube-apiserver container Running
5. `kubectl get nodes` succeeds
6. `kubectl get pods -n kube-system` succeeds

## What cleanup does
Restores the backup if still present. Also regenerates via `kubeadm init phase control-plane apiserver` as a fallback if no backup exists.

## Time budget: 10 min
