#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
mkdir -p /course/16
# keep a private copy of the original for cleanup.bash
[[ -f "$STATE_DIR/q16-coredns-original.yaml" ]] || \
  kubectl -n kube-system get cm coredns -o yaml > "$STATE_DIR/q16-coredns-original.yaml"
kubectl -n kube-system get deploy coredns
echo "[OK] Question 16 lab setup complete."
