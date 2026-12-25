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

MODE=$(cat /root/.cka-sima/q19-mode 2>/dev/null || echo iptables)
POD_IP=$(kubectl -n project-hamster get pod p2-pod -o jsonpath='{.status.podIP}' 2>/dev/null)
export MODE POD_IP
echo "  (mode: $MODE)"

check "Pod 'p2-pod' exists with image nginx:1-alpine" \
  bash -c '[[ "$(kubectl -n project-hamster get pod p2-pod -o jsonpath="{.spec.containers[0].image}")" == "nginx:1-alpine" ]]'
check "Pod 'p2-pod' is Running" \
  bash -c '[[ "$(kubectl -n project-hamster get pod p2-pod -o jsonpath="{.status.phase}")" == "Running" ]]'
check "/course/p2/iptables.txt exists" test -s /course/p2/iptables.txt
check "Service p2-service has been deleted" \
  bash -c '! kubectl -n project-hamster get svc p2-service'

if [[ "$MODE" == "iptables" ]]; then
  check "iptables.txt contains kube-proxy rules for project-hamster/p2-service" \
    bash -c 'grep -q "project-hamster/p2-service" /course/p2/iptables.txt && grep -qE "KUBE-(SVC|SEP)" /course/p2/iptables.txt'
  check "iptables.txt contains the Service port 3000 and target port 80" \
    bash -c 'grep -q -- "--dport 3000" /course/p2/iptables.txt && grep -qE "DNAT.*:80\b" /course/p2/iptables.txt'
  check "iptables.txt only contains p2-service rules" \
    bash -c '! grep -v "p2-service" /course/p2/iptables.txt | grep -qE "^-A"'
  check "No iptables rules for p2-service remain" \
    bash -c '! iptables-save | grep -q p2-service'
else
  check "iptables.txt contains the Cilium frontend on port 3000" \
    grep -qE ":3000/TCP" /course/p2/iptables.txt
  check "iptables.txt contains the backend p2-pod IP on port 80" \
    bash -c '[[ -n "$POD_IP" ]] && grep -qF "$POD_IP:80/TCP" /course/p2/iptables.txt'
  check "No Cilium service with backend p2-pod:80 remains" \
    bash -c '! kubectl -n kube-system exec ds/cilium -c cilium-agent -- cilium-dbg service list 2>/dev/null | grep -qF "$POD_IP:80/TCP"'
fi

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
