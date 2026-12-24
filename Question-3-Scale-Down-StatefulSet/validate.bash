#!/bin/bash
# Validation script for Question 3 - Scale down StatefulSet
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
echo " Validating Question 3: Scale down StatefulSet"
echo "======================================"

check "StatefulSet 'o3db' exists in namespace 'project-h800'" \
  kubectl -n project-h800 get sts o3db

check "StatefulSet 'o3db' spec.replicas is 1" \
  bash -c '[[ "$(kubectl -n project-h800 get sts o3db -o jsonpath="{.spec.replicas}")" == "1" ]]'

check "StatefulSet 'o3db' has 1 ready replica" \
  bash -c '[[ "$(kubectl -n project-h800 get sts o3db -o jsonpath="{.status.readyReplicas}")" == "1" ]]'

check "Only Pod o3db-0 remains (o3db-1 is gone)" \
  bash -c 'kubectl -n project-h800 get pod o3db-0 && ! kubectl -n project-h800 get pod o3db-1'

check "Other workloads untouched (Deployment h800-api still has 1 replica)" \
  bash -c '[[ "$(kubectl -n project-h800 get deploy h800-api -o jsonpath="{.spec.replicas}")" == "1" ]]'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
