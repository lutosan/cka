# Scenario Matrix

| # | Title | Primary Env | Why that env | Concepts tested | Key trap |
|---|-------|-------------|--------------|-----------------|----------|
| 01 | HPA v2 + stabilization | KodeKloud | metrics-server installs cleanly; HPA basics | autoscaling/v2, behavior.scaleDown.stabilizationWindowSeconds, CPU requests required | `autoscaling/v1` silently ignores `behavior` block |
| 02 | Argo CD Helm skip-CRDs | KodeKloud | Helm + internet works reliably | `helm template --skip-crds` vs `--set crds.install=false`, namespace pre-creation | Argo CD moved CRDs to /templates — `--skip-crds` alone doesn't cover them |
| 03 | Resource rebalance | Killercoda | small nodes make Pending realistic | requests vs limits in scheduling; init=max(), containers=sum() | Reducing limits has ZERO effect on scheduling |
| 04 | PriorityClass | KodeKloud | Read-then-create pattern | Scheduling priority; patch path `spec.template.spec.priorityClassName` | Hardcoding the value instead of reading critical class |
| 05 | Node admin (sysctl + modules) | Killercoda | Ubuntu + apt + systemd + root | Persistent `/etc/sysctl.d/` and `/etc/modules-load.d/` | `sysctl -w` is temporary — lost on reboot |
| 06 | StorageClass default | Either | No special requirements | `is-default-class` annotation, WaitForFirstConsumer | Annotation value must be STRING `"true"`, not boolean |
| 07 | CRD discovery | Either | Works anywhere | `kubectl get crd`, `kubectl explain` dot notation | Redirecting output to file is REQUIRED |
| 08 | NodePort | Either | Basic service concepts | `kubectl expose`, selector matching | Pod labels don't match your guess — always `--show-labels` |
| 09 | PVC + Released PV reuse | Either | hostPath is safe everywhere | `claimRef:null` patch, `storageClassName: ""` static binding | Creating PVC without clearing claimRef = PVC stays Pending forever |
| 10 | CNI enforcement | Killercoda | Can install Calico cleanly | NetworkPolicy enforcement, CNI choice | Flannel accepts but silently ignores NetworkPolicy |
| 11 | NGINX TLS 1.3 | Either | ConfigMap edit | NGINX ingress config, reload cycle | Key is `ssl-protocols` (hyphen), value is `TLSv1.3` (lowercase v) |
| 12 | Sidecar logging | Either | Multi-container pods | emptyDir at pod level, shared mountPath | `tail -f` crash-loops if file missing — use `tail -F` |
| 13 | Ingress routing | Either | Needs ingress-nginx | ingressClassName, host-based routing | Missing ingressClassName = silently ignored |
| 14 | Gateway API migration | Either | CRDs installable anywhere | Gateway + HTTPRoute, parentRefs | Routing rules go in HTTPRoute, NOT Gateway |
| 15 | NetworkPolicy AND logic | Killercoda | Live enforcement with Calico | Selector AND logic, namespace labels | Extra hyphen before podSelector = OR (wrong) |
| 16 | Taint + toleration | Either | Both work | Taint effects, toleration matching | Toleration in `spec.template.spec.tolerations` not `spec` |
| 17 | API server recovery | Killercoda | Root + static manifests | Static pod recovery, `kubeadm init phase` | kubectl unavailable — must use crictl + journalctl + vi |

## Env color coding

- **KodeKloud**: multi-cluster, KodeKloud-Kubernetes-Multi-Cluster playground
- **Killercoda**: killercoda.com → Kubernetes scenarios (Ubuntu + kubeadm)
- **Either**: no strong preference — use whatever's open
