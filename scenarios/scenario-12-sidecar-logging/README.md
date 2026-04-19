# Scenario 12 — Sidecar Logging with Shared emptyDir

**Primary environment: Either**

## Objective
An existing Deployment `app` writes logs to `/var/log/app/app.log`. Add a sidecar container that tails that file so its output appears in `kubectl logs`.

## Traps
- emptyDir volume MUST be at `spec.template.spec.volumes` (pod level), NOT inside a container.
- Both containers mount the SAME named volume at the SAME `mountPath`.
- `tail -f` crash-loops if the file doesn't exist yet — use `tail -F` (uppercase).
- `busybox:latest` can be flaky in labs — use `busybox:stable`.

## What setup does
1. Cleans namespace `app-logs`
2. Creates Deployment `app` (1 container, emits logs to /var/log/app/app.log — but has no shared volume and no sidecar yet)

## What verify checks
1. Deployment `app` exists in `app-logs`
2. Has exactly 2 containers (main + sidecar)
3. Pod-level `volumes[]` has an entry with `emptyDir`
4. Both containers mount the same volume at the same path
5. Sidecar's container command contains `tail -F` (not `tail -f`)
6. Pod is 2/2 Ready
7. `kubectl logs <pod> -c <sidecar>` returns non-empty output

## Solution path
```bash
kubectl edit deploy app -n app-logs
# Add volumes at spec.template.spec level:
#   volumes:
#   - name: log-volume
#     emptyDir: {}
# Add volumeMount to the existing container at mountPath /var/log/app
# Add a new container:
#   - name: log-sidecar
#     image: busybox:stable
#     command: ["/bin/sh","-c","tail -F /var/log/app/app.log"]
#     volumeMounts:
#     - name: log-volume
#       mountPath: /var/log/app
```

## Time budget: 6 min
