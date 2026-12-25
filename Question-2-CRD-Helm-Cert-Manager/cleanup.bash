#!/bin/bash
# Cleanup script for Question 2 - CRD, Helm, cert-manager
set -uo pipefail
echo "Cleaning up Question 2: CRD, Helm, cert-manager..."

kubectl delete clusterissuer course-issuer --ignore-not-found
helm -n cert-manager uninstall cert-manager 2>/dev/null || true
kubectl get crd -o name | grep 'cert-manager.io' | xargs -r kubectl delete
kubectl delete ns cert-manager --ignore-not-found
rm -rf /course/2

echo "[OK] Question 2 cleanup complete"
