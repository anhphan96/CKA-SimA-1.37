#!/bin/bash
# Cleanup script for Question 9 - Contact K8s API from inside Pod
set -uo pipefail
echo "Cleaning up Question 9: Contact K8s API from inside Pod..."

kubectl delete ns project-swan --ignore-not-found
kubectl delete clusterrolebinding secret-reader --ignore-not-found
kubectl delete clusterrole secret-reader --ignore-not-found
rm -rf /course/9 ~/9.yaml

echo "[OK] Question 9 cleanup complete"
