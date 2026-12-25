#!/bin/bash
# Cleanup script for Question 3 - Scale down StatefulSet
set -uo pipefail
echo "Cleaning up Question 3: Scale down StatefulSet..."

kubectl delete ns project-h800 --ignore-not-found

echo "[OK] Question 3 cleanup complete"
