#!/usr/bin/env bash
# lib/cleanup.sh — reusable cleanup primitives. Source this AFTER common.sh.

# Delete namespace (ignore-not-found, async)
safe_delete_ns() {
    local ns
    for ns in "$@"; do
        [ -z "$ns" ] && continue
        # Refuse to delete critical system namespaces
        case "$ns" in
            kube-system|kube-public|kube-node-lease|default)
                log_warn "refusing to delete system namespace: $ns"
                continue
                ;;
        esac
        kubectl delete namespace "$ns" --ignore-not-found=true --wait=false >/dev/null 2>&1 || true
    done
}

# Remove a specific taint from all nodes
untaint_all_nodes() {
    local taint_key="$1"
    [ -z "$taint_key" ] && return 1
    local nodes
    nodes=$(kubectl get nodes -o name 2>/dev/null)
    for n in $nodes; do
        kubectl taint "$n" "${taint_key}-" >/dev/null 2>&1 || true
    done
}

# Remove all argoproj.io CRDs (scenario 02)
safe_delete_argoproj_crds() {
    kubectl get crd -o name 2>/dev/null | grep argoproj.io | xargs -r kubectl delete --ignore-not-found=true >/dev/null 2>&1 || true
}

# Remove a Helm release if present
remove_helm_release() {
    local release="$1" ns="$2"
    if command -v helm >/dev/null 2>&1; then
        helm uninstall "$release" -n "$ns" >/dev/null 2>&1 || true
    fi
}

# Scale deployment to 0 (idempotent)
scale_deployment_zero() {
    local name="$1" ns="$2"
    kubectl scale deployment "$name" -n "$ns" --replicas=0 >/dev/null 2>&1 || true
}

# Delete specific PV by name if in Available or Released state
safe_delete_pv_if_unbound() {
    local pv="$1"
    local phase
    phase=$(kubectl get pv "$pv" -o jsonpath='{.status.phase}' 2>/dev/null || true)
    if [ "$phase" = "Available" ] || [ "$phase" = "Released" ]; then
        kubectl patch pv "$pv" -p '{"metadata":{"finalizers":null}}' >/dev/null 2>&1 || true
        kubectl delete pv "$pv" --ignore-not-found=true --wait=false >/dev/null 2>&1 || true
    fi
}

# Restore a static-pod manifest backup if one exists
restore_manifest_backup() {
    local manifest_path="$1" backup_path="$2"
    if [ -f "$backup_path" ]; then
        cp -a "$backup_path" "$manifest_path"
        log_ok "restored $manifest_path from $backup_path"
        return 0
    fi
    return 1
}
