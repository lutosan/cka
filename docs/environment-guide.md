# Environment Guide

## When to use KodeKloud

- Scenarios 01, 02, 04: standard API server tasks with Helm and metrics-server
- Multi-cluster context switching practice (not tested here but useful)
- When Killercoda is not available

**Pros:** stable, multiple K8s versions (1.24 / 1.29 / 1.30), internet access
**Cons:** nodes are often large (hard to force Pending pods), worker nodes may be Alpine or locked, cannot break the control plane cleanly

## When to use Killercoda

- Scenario 05 (node admin): needs Ubuntu + apt + systemd + root on the node
- Scenario 10 (CNI): can actually install Calico
- Scenario 15 (NetworkPolicy live tests): needs policy-enforcing CNI
- Scenario 17 (apiserver recovery): needs `/etc/kubernetes/manifests` and root
- Scenario 03 (resource rebalance): small nodes make pressure realistic

Also: when you want a totally throwaway cluster you can wreck.

**Pros:** real kubeadm clusters, Ubuntu everywhere, root on all nodes, can break the control plane without consequence
**Cons:** single cluster per session, time-limited (~60 min per session), less persistence between tabs

## OS differences

| Thing | KodeKloud | Killercoda |
|-------|-----------|------------|
| controlplane OS | Varies | Ubuntu 22.04 |
| worker OS | Sometimes Alpine | Ubuntu 22.04 |
| apt available on target node | ❌ sometimes | ✅ always |
| systemd active | ✅ usually | ✅ always |
| root on nodes | ⚠️ via specific terminals | ✅ always (on Killercoda terminals you're already root) |

## CNI differences

| Env | CNI | NetworkPolicy enforcement |
|-----|-----|---------------------------|
| KodeKloud | Varies (often Flannel in basic playgrounds) | ❌ not enforced unless Calico |
| Killercoda (Kubernetes scenarios) | Calico preinstalled on most templates | ✅ enforced |

## Control-plane access differences

| Env | Can SSH to controlplane? | Can edit /etc/kubernetes/manifests? | Can break apiserver? |
|-----|--------------------------|--------------------------------------|----------------------|
| KodeKloud | Usually yes | Sometimes, varies by lab | ⚠️ risky, may end session |
| Killercoda | ✅ yes, terminal tab is the controlplane | ✅ always | ✅ meant to be broken |

## Running dangerous scenarios safely

- Scenario 17 requires typing `break it` at the prompt before it actually sabotages. The backup path is `/root/kube-apiserver.yaml.ORIGINAL`. Running `./run.sh cleanup 17` restores from that backup OR runs `kubeadm init phase control-plane apiserver` as fallback.
- Scenario 05 modifies system-level sysctl + /etc/modules-load.d — those changes survive reboot but are reverted by `./run.sh cleanup 05`.
- Everything else is namespace-scoped and removed by cleanup.
