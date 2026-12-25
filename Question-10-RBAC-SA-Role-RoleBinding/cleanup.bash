#!/bin/bash
# Cleanup script for Question 10 - RBAC ServiceAccount Role RoleBinding
set -uo pipefail
echo "Cleaning up Question 10: RBAC ServiceAccount Role RoleBinding..."

kubectl -n project-hamster delete rolebinding processor --ignore-not-found
kubectl -n project-hamster delete role processor --ignore-not-found
kubectl -n project-hamster delete sa processor --ignore-not-found
kubectl delete ns project-hamster --ignore-not-found

echo "[OK] Question 10 cleanup complete"
