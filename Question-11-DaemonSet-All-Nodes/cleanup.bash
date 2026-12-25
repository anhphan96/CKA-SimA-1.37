#!/bin/bash
# Cleanup script for Question 11 - DaemonSet on all Nodes
set -uo pipefail
echo "Cleaning up Question 11: DaemonSet on all Nodes..."

kubectl -n project-tiger delete ds ds-important --ignore-not-found
rm -f ~/11.yaml

kubectl delete ns project-tiger --ignore-not-found
echo "[OK] Question 11 cleanup complete"
