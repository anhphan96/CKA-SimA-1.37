#!/bin/bash
# Cleanup script for Question 6 - Storage, PV, PVC, Pod volume
set -uo pipefail
echo "Cleaning up Question 6: Storage, PV, PVC, Pod volume..."

kubectl delete ns project-t230 --ignore-not-found --wait=true
kubectl delete pv safari-pv --ignore-not-found
if [[ -f /root/.cka-sima/q6-default-sc ]]; then
  for SC in $(cat /root/.cka-sima/q6-default-sc); do
    kubectl patch sc "$SC" -p '{"metadata":{"annotations":{"storageclass.kubernetes.io/is-default-class":"true"}}}' || true
  done
  rm -f /root/.cka-sima/q6-default-sc
fi
rm -f ~/6_pv.yaml ~/6_pvc.yaml ~/6_dep.yaml

echo "[OK] Question 6 cleanup complete"
