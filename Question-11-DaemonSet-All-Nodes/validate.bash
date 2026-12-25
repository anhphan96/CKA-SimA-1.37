#!/bin/bash
# Validation script for Question 11 - DaemonSet on all Nodes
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
echo " Validating Question 11: DaemonSet on all Nodes"
echo "======================================"

ds() { kubectl -n project-tiger get ds ds-important -o jsonpath="$1"; }
export -f ds

check "DaemonSet 'ds-important' exists in project-tiger" kubectl -n project-tiger get ds ds-important
check "DaemonSet has label id=ds-important" bash -c '[[ "$(ds "{.metadata.labels.id}")" == "ds-important" ]]'
check "DaemonSet has label uuid=18426a0b-5f59-4e10-923f-c0e078e82462" \
  bash -c '[[ "$(ds "{.metadata.labels.uuid}")" == "18426a0b-5f59-4e10-923f-c0e078e82462" ]]'
check "Pod template has both labels" \
  bash -c '[[ "$(ds "{.spec.template.metadata.labels.id} {.spec.template.metadata.labels.uuid}")" == "ds-important 18426a0b-5f59-4e10-923f-c0e078e82462" ]]'
check "Image is httpd:2-alpine" bash -c '[[ "$(ds "{.spec.template.spec.containers[0].image}")" == "httpd:2-alpine" ]]'
check "Requests cpu 10m and memory 10Mi" \
  bash -c '[[ "$(ds "{.spec.template.spec.containers[0].resources.requests.cpu} {.spec.template.spec.containers[0].resources.requests.memory}")" == "10m 10Mi" ]]'
check "Desired Pods == number of nodes (runs on controlplane too)" \
  bash -c '[[ "$(ds "{.status.desiredNumberScheduled}")" == "$(kubectl get nodes --no-headers | wc -l)" ]]'
check "All DaemonSet Pods ready (waits up to 90s)" \
  timeout --foreground $((FAIL ? 3 : 90)) bash -c 'until [[ "$(ds "{.status.numberReady}")" == "$(kubectl get nodes --no-headers | wc -l)" ]]; do sleep 3; done'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
