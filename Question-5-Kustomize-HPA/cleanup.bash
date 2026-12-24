#!/bin/bash
# Cleanup script for Question 5 - Kustomize configure HPA Autoscaler
set -uo pipefail
echo "Cleaning up Question 5: Kustomize configure HPA Autoscaler..."

kubectl delete ns api-gateway-staging api-gateway-prod --ignore-not-found
rm -rf /course/5
# metrics-server is left installed (also used by Question 7)

echo "[OK] Question 5 cleanup complete"
