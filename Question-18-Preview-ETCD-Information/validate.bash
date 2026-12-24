#!/bin/bash
# Validation script for Question 18 - Preview ETCD Information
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
echo " Validating Question 18: Preview ETCD Information"
echo "======================================"

F=/course/p1/etcd-info.txt
M=/etc/kubernetes/manifests/etcd.yaml
export F M

check "$F exists" test -s "$F"
check "Contains the server private key location" \
  bash -c 'KEY=$(grep -oP "(?<=--key-file=)\S+" "$M"); grep -qF "$KEY" "$F"'
check "Contains the server certificate expiration date" \
  bash -c 'CRT=$(grep -oP "(?<=--cert-file=)\S+" "$M"); EXP=$(openssl x509 -noout -enddate -in "$CRT" | cut -d= -f2 | norm); grep -qF "$EXP" <(norm < "$F")'
check "States that client certificate authentication is enabled" \
  bash -c 'grep -q -- "--client-cert-auth=true" "$M" && grep -iE "client" "$F" | grep -qiE "\b(yes|true|enabled)\b"'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
