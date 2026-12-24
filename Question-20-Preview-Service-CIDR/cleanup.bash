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
  # The solution deleted the default ServiceCIDR 'kubernetes'; it stays Terminating
  # (the kubernetes Service still holds 10.96.0.1) and blocks all new Service IPs
  # ("range is full"). Drop the finalizers so the apiserver recreates it from its flags.
  for C in kubernetes svc-cidr-new; do
    if [[ -n "$(kubectl get servicecidr "$C" -o jsonpath='{.metadata.deletionTimestamp}' 2>/dev/null)" ]]; then
      kubectl patch servicecidr "$C" --type=json -p '[{"op":"remove","path":"/metadata/finalizers"}]' || true
    fi
  done
  timeout 120 bash -c 'until [[ -n "$(kubectl get servicecidr kubernetes -o name 2>/dev/null)" && -z "$(kubectl get servicecidr kubernetes -o jsonpath="{.metadata.deletionTimestamp}")" ]]; do sleep 5; done'
  if kubectl create svc clusterip q20-cleanup-test --tcp=80 >/dev/null 2>&1; then
    kubectl delete svc q20-cleanup-test >/dev/null 2>&1
    echo "Service IP allocation works again"
  else
    echo "WARNING: Services still cannot get an IP - restart the Killercoda environment."
  fi
  rm -rf "$B"
fi

echo "[OK] Question 20 cleanup complete"
