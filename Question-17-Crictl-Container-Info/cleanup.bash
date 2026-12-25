#!/bin/bash
# Cleanup script for Question 17 - Find Container of Pod and check info
set -uo pipefail
echo "Cleaning up Question 17: Find Container of Pod and check info..."

kubectl -n project-tiger delete pod tigers-reunite --ignore-not-found
kubectl -n project-tiger delete deploy tigers-for-rent-web --ignore-not-found
rm -rf /course/17

kubectl delete ns project-tiger --ignore-not-found
echo "[OK] Question 17 cleanup complete"
