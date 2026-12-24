#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
kubectl create ns project-tiger --dry-run=client -o yaml | kubectl apply -f -
WORKERS=$(kubectl get nodes -l '!node-role.kubernetes.io/control-plane' --no-headers | wc -l)
echo "Worker nodes in this cluster: $WORKERS"
echo "[OK] Question 12 lab setup complete."
