#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
kubectl create ns project-tiger --dry-run=client -o yaml | kubectl apply -f -
kubectl -n project-tiger create deployment tigers-for-rent-web --image=httpd:2-alpine --replicas=2 \
  --dry-run=client -o yaml | kubectl apply -f -
mkdir -p /course/17
echo "[OK] Question 17 lab setup complete."
