#!/bin/bash
# Cleanup script for Question 4 - Find Pods first to be terminated
set -uo pipefail
echo "Cleaning up Question 4: Find Pods first to be terminated..."

kubectl delete ns project-c13 --ignore-not-found
rm -rf /course/4

echo "[OK] Question 4 cleanup complete"
