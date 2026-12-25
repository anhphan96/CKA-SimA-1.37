#!/bin/bash
# Validation script for Question 17 - Find Container of Pod and check info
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
echo " Validating Question 17: Find Container of Pod and check info"
echo "======================================"

P() { kubectl -n project-tiger get pod tigers-reunite -o jsonpath="$1"; }
export -f P

check "Pod 'tigers-reunite' exists in project-tiger" kubectl -n project-tiger get pod tigers-reunite
check "Pod image is httpd:2-alpine" bash -c '[[ "$(P "{.spec.containers[0].image}")" == "httpd:2-alpine" ]]'
check "Pod labels pod=container and container=pod" \
  bash -c '[[ "$(P "{.metadata.labels.pod} {.metadata.labels.container}")" == "container pod" ]]'
check "Pod is Running" bash -c '[[ "$(P "{.status.phase}")" == "Running" ]]'
check "/course/17/pod-container.txt exists" test -s /course/17/pod-container.txt
check "pod-container.txt starts with the container ID (>=12 chars)" \
  bash -c 'CID=$(P "{.status.containerStatuses[0].containerID}" | sed "s#.*://##"); ID=$(awk "NR==1{print \$1}" /course/17/pod-container.txt); [[ ${#ID} -ge 12 && "$CID" == "$ID"* ]]'
check "pod-container.txt contains runtimeType io.containerd.runc.v2" \
  grep -q "io.containerd.runc.v2" /course/17/pod-container.txt
check "/course/17/pod-container.log exists" test -s /course/17/pod-container.log
check "pod-container.log contains the container logs" \
  bash -c 'L=$(kubectl -n project-tiger logs tigers-reunite 2>&1 | grep -m1 -E "AH0|Apache" | sed "s/\[[^]]*\]//g" | cut -c1-40); [[ -n "$L" ]] && grep -qF "$L" <(sed "s/\[[^]]*\]//g" /course/17/pod-container.log)'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
