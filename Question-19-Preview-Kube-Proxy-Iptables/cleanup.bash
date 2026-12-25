#!/bin/bash
# Cleanup script for Question 19 - Preview Kube-Proxy iptables
set -uo pipefail
echo "Cleaning up Question 19: Preview Kube-Proxy iptables..."

kubectl -n project-hamster delete svc p2-service --ignore-not-found
kubectl -n project-hamster delete pod p2-pod --ignore-not-found --force --grace-period=0 2>/dev/null
kubectl delete ns project-hamster --ignore-not-found
rm -rf /course/p2 /root/.cka-sima/q19-mode

echo "[OK] Question 19 cleanup complete"
