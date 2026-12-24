#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
kubectl create ns project-hamster --dry-run=client -o yaml | kubectl apply -f -
mkdir -p /course/p2
MODE=$(kubectl -n kube-system get cm kube-proxy -o jsonpath='{.data.config\.conf}' 2>/dev/null | awk '/^mode:/{print $2}')
echo "kube-proxy mode: ${MODE:-default (iptables)}"
echo "[OK] Question 19 (Preview 2) lab setup complete."
