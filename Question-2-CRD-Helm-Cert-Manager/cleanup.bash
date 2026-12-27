#!/bin/bash
# Cleanup script for Question 2 - CRD, Helm, cert-manager
set -uo pipefail
echo "Cleaning up Question 2: CRD, Helm, cert-manager..."

kubectl delete clusterissuer course-issuer --ignore-not-found
# every release of the cert-manager chart, whatever its name or namespace
helm list -A 2>/dev/null | awk 'NR>1 && $9 ~ /^cert-manager-/ {print $2" "$1}' | while read -r ns rel; do
  helm -n "$ns" uninstall "$rel" 2>/dev/null || true
done
helm -n cert-manager uninstall cert-manager 2>/dev/null || true
kubectl get crd -o name | grep 'cert-manager.io' | xargs -r kubectl delete
kubectl delete ns cert-manager --ignore-not-found
rm -rf /course/2

echo "[OK] Question 2 cleanup complete"
