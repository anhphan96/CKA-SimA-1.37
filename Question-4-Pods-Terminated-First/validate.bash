#!/bin/bash
# Validation script for Question 4 - Find Pods first to be terminated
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
echo " Validating Question 4: Find Pods first to be terminated"
echo "======================================"

check "/course/4/pods-terminated-first.txt exists" \
  test -s /course/4/pods-terminated-first.txt

check "File contains exactly the BestEffort Pods (c13-3cc-runner-heavy-*)" \
  bash -c 'diff <(kubectl -n project-c13 get pod -o jsonpath="{range .items[*]}{.metadata.name} {.status.qosClass}{\"\n\"}" | awk "\$2==\"BestEffort\"{print \$1}" | sort) <(sed "s/^\s*//;s/\s*$//;/^$/d" /course/4/pods-terminated-first.txt | sort)'

check "File does not contain Pods that have requests (Burstable/Guaranteed)" \
  bash -c '! grep -qE "c13-2x3-|c13-3cc-data|c13-3cc-web" /course/4/pods-terminated-first.txt'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
