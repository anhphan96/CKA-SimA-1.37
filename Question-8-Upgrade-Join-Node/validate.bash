#!/bin/bash
# Validation script for Question 8 - Update Kubernetes Version and join cluster
set -uo pipefail

PASS=0
FAIL=0
TOTAL=0

check() {
  local description="$1"
  shift
  TOTAL=$((TOTAL + 1))
  if "$@" >/dev/null 2>&1; then
    echo "  PASS: $description"
    PASS=$((PASS + 1))
  else
    echo "  FAIL: $description"
    FAIL=$((FAIL + 1))
  fi
}

# squeeze whitespace (openssl pads single-digit days with two spaces)
norm() { tr -s '[:space:]' ' ' | sed 's/^ //; s/ $//'; }
export -f norm

echo "======================================"
echo " Validating Question 8: Update Kubernetes Version and join cluster"
echo "======================================"

WORKER=$(cat /root/.cka-sima/q8-worker 2>/dev/null || echo node01)
CP=$(hostname)
export WORKER CP

check "Node $WORKER is part of the cluster" \
  kubectl get node "$WORKER"

check "Node $WORKER is Ready" \
  kubectl wait node "$WORKER" --for=condition=Ready --timeout=$((FAIL ? 3 : 60))s

check "$WORKER kubelet version equals controlplane version" \
  bash -c '[[ "$(kubectl get node "$WORKER" -o jsonpath="{.status.nodeInfo.kubeletVersion}")" == "$(kubectl get node "$CP" -o jsonpath="{.status.nodeInfo.kubeletVersion}")" ]]'

check "$WORKER kubectl client version equals controlplane version" \
  bash -c 'CPV=$(kubectl get node "$CP" -o jsonpath="{.status.nodeInfo.kubeletVersion}"); ssh -o StrictHostKeyChecking=no "$WORKER" kubectl version --client 2>/dev/null | grep -q "Client Version: $CPV"'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
