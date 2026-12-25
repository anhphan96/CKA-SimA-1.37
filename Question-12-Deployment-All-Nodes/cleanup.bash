#!/bin/bash
# Cleanup script for Question 12 - Deployment on all Nodes
set -uo pipefail
echo "Cleaning up Question 12: Deployment on all Nodes..."

kubectl -n project-tiger delete deploy deploy-important --ignore-not-found
rm -f ~/12.yaml

kubectl delete ns project-tiger --ignore-not-found
echo "[OK] Question 12 cleanup complete"
