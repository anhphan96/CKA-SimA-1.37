#!/bin/bash
# Validation script for Question 19 - Preview Kube-Proxy iptables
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
echo " Validating Question 19: Preview Kube-Proxy iptables"
echo "======================================"

check "Pod 'p2-pod' exists with image nginx:1-alpine" \
  bash -c '[[ "$(kubectl -n project-hamster get pod p2-pod -o jsonpath="{.spec.containers[0].image}")" == "nginx:1-alpine" ]]'
check "Pod 'p2-pod' is Running" \
  bash -c '[[ "$(kubectl -n project-hamster get pod p2-pod -o jsonpath="{.status.phase}")" == "Running" ]]'
check "/course/p2/iptables.txt exists" test -s /course/p2/iptables.txt
check "iptables.txt contains kube-proxy rules for project-hamster/p2-service" \
  bash -c 'grep -q "project-hamster/p2-service" /course/p2/iptables.txt && grep -qE "KUBE-(SVC|SEP)" /course/p2/iptables.txt'
check "iptables.txt contains the Service port 3000 and target port 80" \
  bash -c 'grep -q -- "--dport 3000" /course/p2/iptables.txt && grep -qE "DNAT.*:80\b" /course/p2/iptables.txt'
check "iptables.txt only contains p2-service rules" \
  bash -c '! grep -v "p2-service" /course/p2/iptables.txt | grep -qE "^-A"'
check "Service p2-service has been deleted" \
  bash -c '! kubectl -n project-hamster get svc p2-service'
check "No iptables rules for p2-service remain" \
  bash -c '! iptables-save | grep -q p2-service'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
