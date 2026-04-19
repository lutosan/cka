# Troubleshooting Notes

## Common failures and fixes

### setup.sh fails with "cannot reach cluster"
- `kubectl config current-context` — are you on the right cluster?
- On KodeKloud: `kubectl config use-context <cluster-name>`
- On Killercoda: the default context should already be the controlplane

### Scenario 01: HPA shows `<unknown>/50%`
- metrics-server takes 30-60s on first start. Wait and re-verify.
- Confirm: `kubectl top nodes` works. If it fails with x509 errors, metrics-server needs `--kubelet-insecure-tls` (setup.sh adds this).

### Scenario 05: verify fails "module not loaded"
- `modprobe br_netfilter` now
- Some kernels have it built-in. Check with `cat /proc/modules | grep br_netfilter` or `sysctl net.bridge.bridge-nf-call-iptables` — if the sysctl exists at all, the module is effectively there.

### Scenario 09: PVC stays Pending
Three causes:
1. You forgot to `kubectl patch pv mariadb-pv -p '{"spec":{"claimRef":null}}'`
2. `storageClassName` in PVC doesn't match PV's (both must be empty string `""`)
3. PVC `accessModes` or `storage` request doesn't match PV

### Scenario 10: verify fails on Flannel cluster
Flannel doesn't enforce NetworkPolicy. Either install Calico (setup.sh tells you how) or switch to Killercoda.

### Scenario 15: all "ALLOWED" and "BLOCKED" tests seem to pass on Flannel
That's the ghost-pass problem — Flannel isn't actually enforcing. The verify script warns about this. For real validation use Killercoda (Calico).

### Scenario 17: kubectl still broken after fix
- Wait 30-60s for kubelet to restart apiserver
- Check the sabotage IP is really gone: `grep 192.0.2.99 /etc/kubernetes/manifests/kube-apiserver.yaml`
- Check the container: `crictl ps -a | grep kube-apiserver` — look for recent restarts and exit codes
- Check kubelet: `journalctl -u kubelet -n 50 --no-pager`
- Last resort: `./run.sh cleanup 17` (restores backup)

### Ingress ADDRESS column empty (scenarios 11, 13)
- ingress-nginx controller is still starting. Wait 15-30s.
- `kubectl get pods -n ingress-nginx` — all should be Running

### Gateway CRDs missing (scenario 14)
- setup.sh auto-installs them; if you skipped setup or the install failed, run:
  `kubectl apply -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.0.0/standard-install.yaml`

## When a scenario breaks "too hard"

1. `./run.sh cleanup <num>` — most scenarios are safe to nuke and retry
2. If cleanup fails: `kubectl delete namespace <ns> --force --grace-period=0`
3. For PV stuck in Terminating: `kubectl patch pv <name> -p '{"metadata":{"finalizers":null}}'`
4. For scenario 17 destroying the cluster: use Killercoda's "reset" button on the scenario page — gives you a fresh cluster in 30s

## Speed tips

- `alias k=kubectl` and `export do='--dry-run=client -o yaml'`
- `kubectl config set-context --current --namespace=X` to avoid typing `-n X` everywhere
- `kubectl explain <kind>.spec.<field>` is always faster than googling
- For Helm: `helm template` lets you preview without installing

## Known limitations

- Scenario 03 may not produce Pending pods on very large KodeKloud nodes (setup.sh warns if it detects this)
- Scenario 10: some Killercoda templates already have Calico, so the "ghost pass" state doesn't exist — the scenario still exercises the validation flow
- Scenario 14: Gateway API without a real Gateway controller can't actually route traffic — we validate the YAML structure only (which is what the exam tests anyway)
