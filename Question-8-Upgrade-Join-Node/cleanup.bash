#!/bin/bash
# Cleanup script for Question 8 - Update Kubernetes Version and join cluster
set -uo pipefail
echo "Cleaning up Question 8: Update Kubernetes Version and join cluster..."

WORKER=$(cat /root/.cka-sima/q8-worker 2>/dev/null || echo node01)
ssh -o StrictHostKeyChecking=no "$WORKER" 'rm -f /etc/apt/sources.list.d/kubernetes-prev.list /etc/apt/keyrings/kubernetes-prev-apt-keyring.gpg; apt-get update -qq' 2>/dev/null || true
rm -f /root/.cka-sima/q8-worker
if ! kubectl get node "$WORKER" >/dev/null 2>&1; then
  echo "WARNING: $WORKER is still not joined. Finish the solution (kubeadm join) or restart the Killercoda environment."
fi

echo "[OK] Question 8 cleanup complete"
