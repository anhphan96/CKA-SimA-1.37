#!/bin/bash
# Cleanup script for Question 13 - Gateway API Ingress
set -uo pipefail
echo "Cleaning up Question 13: Gateway API Ingress..."

kubectl delete ns project-r500 --ignore-not-found
kubectl delete -f https://raw.githubusercontent.com/nginx/nginx-gateway-fabric/v1.6.2/deploy/nodeport/deploy.yaml --ignore-not-found >/dev/null 2>&1 || true
sed -i '/r500\.gateway/d' /etc/hosts
rm -rf /course/13 ~/13.yaml
# Gateway API CRDs are left installed (harmless)

echo "[OK] Question 13 cleanup complete"
