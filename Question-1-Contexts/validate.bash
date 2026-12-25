#!/bin/bash
# Validation script for Question 1 - Contexts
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
echo " Validating Question 1: Contexts"
echo "======================================"

KC=/course/1/kubeconfig

check "/course/1/contexts lists exactly the 3 context names" \
  bash -c 'diff <(sort -u /course/1/contexts | sed "/^\s*$/d") <(printf "cluster-admin\ncluster-w100\ncluster-w200\n")'

check "/course/1/current-context is cluster-w200" \
  bash -c '[[ "$(tr -d "[:space:]" < /course/1/current-context)" == "cluster-w200" ]]'

check "/course/1/cert is a valid PEM certificate" \
  openssl x509 -in /course/1/cert -noout

check "/course/1/cert matches the decoded client-certificate of account-0027" \
  bash -c 'diff -wB <(kubectl --kubeconfig '"$KC"' config view --raw -o jsonpath="{.users[?(@.name==\"account-0027@internal\")].user.client-certificate-data}" | base64 -d) /course/1/cert'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
