#!/bin/bash
# Validation script for Question 7 - Node and Pod Resource Usage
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
echo " Validating Question 7: Node and Pod Resource Usage"
echo "======================================"

check "/course/7/node.sh exists" test -s /course/7/node.sh
check "/course/7/pod.sh exists" test -s /course/7/pod.sh
check "node.sh uses 'kubectl top node' (no alias)" \
  bash -c 'grep -qE "^\s*kubectl\s+top\s+(node|nodes|no)\b" /course/7/node.sh'
check "pod.sh uses 'kubectl top pod' (no alias)" \
  bash -c 'grep -qE "^\s*kubectl\s+top\s+(pod|pods|po)\b" /course/7/pod.sh'
check "pod.sh shows containers (--containers)" \
  bash -c 'grep -qE -- "--containers(=true)?(\s|$)" /course/7/pod.sh'
check "node.sh runs successfully (waits up to 90s for metrics)" \
  timeout --foreground $((FAIL ? 3 : 90)) bash -c 'until bash /course/7/node.sh; do sleep 5; done'
check "pod.sh runs successfully" \
  timeout --foreground $((FAIL ? 3 : 60)) bash -c 'until bash /course/7/pod.sh; do sleep 5; done'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
