#!/bin/bash
# Cleanup script for Question 15 - NetworkPolicy
set -uo pipefail
echo "Cleaning up Question 15: NetworkPolicy..."

kubectl delete ns project-snake --ignore-not-found
rm -f ~/15_np.yaml

echo "[OK] Question 15 cleanup complete"
