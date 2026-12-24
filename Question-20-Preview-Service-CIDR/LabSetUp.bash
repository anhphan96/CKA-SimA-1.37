#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
B="$STATE_DIR/q20"
mkdir -p "$B"
[[ -f "$B/kube-apiserver.yaml" ]] || cp /etc/kubernetes/manifests/kube-apiserver.yaml "$B/"
[[ -f "$B/kube-controller-manager.yaml" ]] || cp /etc/kubernetes/manifests/kube-controller-manager.yaml "$B/"
kubectl get servicecidr 2>/dev/null || echo "(ServiceCIDR API not available in this cluster version)"
echo "Current Service CIDR: $(grep -oP '(?<=--service-cluster-ip-range=)\S+' /etc/kubernetes/manifests/kube-apiserver.yaml)"
echo "[OK] Question 20 (Preview 3) lab setup complete."
echo "WARNING: this question changes the control plane. Run cleanup.bash afterwards (or restart Killercoda)."
