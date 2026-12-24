#!/bin/bash
# Cleanup script for Question 20 - Preview Change Service CIDR
set -uo pipefail
echo "Cleaning up Question 20: Preview Change Service CIDR..."

B=/root/.cka-sima/q20
kubectl delete svc check-ip-service check-ip-service2 --ignore-not-found
kubectl delete pod check-ip --ignore-not-found --force --grace-period=0 2>/dev/null
if [[ -f "$B/kube-apiserver.yaml" ]]; then
  echo "Restoring original kube-apiserver and kube-controller-manager manifests..."
  cp "$B/kube-apiserver.yaml" /etc/kubernetes/manifests/kube-apiserver.yaml
  cp "$B/kube-controller-manager.yaml" /etc/kubernetes/manifests/kube-controller-manager.yaml
  sleep 20
  timeout 180 bash -c 'until kubectl get --raw=/readyz >/dev/null 2>&1; do sleep 5; done'
  kubectl delete servicecidr svc-cidr-new --ignore-not-found --wait=false
  rm -rf "$B"
  echo "If 'kubectl get servicecidr' still looks odd, restart the Killercoda environment."
fi

echo "[OK] Question 20 cleanup complete"
