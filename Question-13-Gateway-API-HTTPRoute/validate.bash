#!/bin/bash
# Validation script for Question 13 - Gateway API Ingress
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
echo " Validating Question 13: Gateway API Ingress"
echo "======================================"

U=r500.gateway:30080
export U

check "HTTPRoute 'traffic-director' exists in project-r500" \
  kubectl -n project-r500 get httproute traffic-director
check "HTTPRoute references Gateway 'main'" \
  bash -c 'kubectl -n project-r500 get httproute traffic-director -o jsonpath="{.spec.parentRefs[*].name}" | grep -qw main'
check "HTTPRoute is Accepted by the Gateway" \
  bash -c 'kubectl -n project-r500 get httproute traffic-director -o jsonpath="{.status.parents[*].conditions[?(@.type==\"Accepted\")].status}" | grep -q True'
check "curl $U/desktop -> Web Desktop App" \
  bash -c 'curl -s -m 5 $U/desktop | grep -q "Web Desktop App"'
check "curl $U/mobile -> Web Mobile App" \
  bash -c 'curl -s -m 5 $U/mobile | grep -q "Web Mobile App"'
check "curl $U/auto -H 'User-Agent: mobile' -> Web Mobile App" \
  bash -c 'curl -s -m 5 -H "User-Agent: mobile" $U/auto | grep -q "Web Mobile App"'
check "curl $U/auto (default User-Agent) -> Web Desktop App" \
  bash -c 'curl -s -m 5 $U/auto | grep -q "Web Desktop App"'
check "curl $U/auto -H 'User-Agent: mobile-x' -> Web Desktop App (exact match)" \
  bash -c 'curl -s -m 5 -H "User-Agent: mobile-x" $U/auto | grep -q "Web Desktop App"'
check "Unknown path still 404" \
  bash -c '[[ "$(curl -s -o /dev/null -w "%{http_code}" -m 5 $U/unknown)" == "404" ]]'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
