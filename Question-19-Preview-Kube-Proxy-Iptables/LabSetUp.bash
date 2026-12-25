#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
kubectl create ns project-hamster --dry-run=client -o yaml | kubectl apply -f -
mkdir -p /course/p2
if kubectl -n kube-system get ds kube-proxy >/dev/null 2>&1; then
  echo iptables > "$STATE_DIR/q19-mode"
  echo "kube-proxy found -> do the task with iptables-save"
else
  echo cilium > "$STATE_DIR/q19-mode"
  echo "NOTE: no kube-proxy in this cluster (Killercoda: Cilium kube-proxy replacement)."
  echo "      Do the task with the Cilium service table instead of iptables (see Questions.bash)."
fi
echo "[OK] Question 19 (Preview 2) lab setup complete."
