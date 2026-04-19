# Scenario 05 — Node Admin: sysctl + Package Install

**Primary environment: Killercoda**  (Ubuntu + apt + systemd + root on node)
**Not supported: KodeKloud** — nodes may be Alpine or locked down

Run this ON THE NODE as root:
```bash
ssh controlplane   # or node01
sudo -i
cd /path/to/cka-v2
./run.sh setup 05
```

## Objective

Two tasks in one scenario (mirrors real exam style):

### Task A — Persistent sysctl
Set these four values PERSISTENTLY (survive reboot):
- `net.bridge.bridge-nf-call-iptables  = 1`
- `net.bridge.bridge-nf-call-ip6tables = 1`
- `net.ipv4.ip_forward                 = 1`
- `net.netfilter.nf_conntrack_max      = 131072`

### Task B — Kernel module persistence
Load `br_netfilter` now AND persist across reboots via `/etc/modules-load.d/`.

### Task C — Package install (conditional)
If the setup downloads a `.deb` package to `/root/`, install it with `dpkg -i`, then `systemctl enable --now` the service.

## Traps
- `sysctl -w` is TEMPORARY — lost on reboot. Must use `/etc/sysctl.d/`.
- `bridge-nf-call-*` sysctls only work if `br_netfilter` module is loaded FIRST.
- `modprobe` only loads for this boot — you need `/etc/modules-load.d/` for persistence.

## What setup does
1. Detects OS and fails with clear message if not Ubuntu/Debian with systemd
2. Zeroes out the four sysctl values so you have to fix them
3. Unloads `br_netfilter` if loaded
4. Removes any prior `/etc/sysctl.d/99-kubernetes.conf`

## What verify checks (as root)
1. A file in `/etc/sysctl.d/` contains the four values
2. `sysctl -n net.ipv4.ip_forward` returns 1 (live)
3. `sysctl -n net.bridge.bridge-nf-call-iptables` returns 1
4. `lsmod | grep br_netfilter` shows the module loaded
5. `/etc/modules-load.d/` has a file mentioning `br_netfilter`

## Recommended path
```bash
# persistent sysctl
cat <<SYS > /etc/sysctl.d/99-kubernetes.conf
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward                 = 1
net.netfilter.nf_conntrack_max      = 131072
SYS

# module load now + persist
modprobe br_netfilter
echo 'br_netfilter' > /etc/modules-load.d/br_netfilter.conf

# apply without reboot
sysctl --system
```

## Time budget: 6 min
