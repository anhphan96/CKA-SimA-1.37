#!/bin/bash
# Validation script for Question 14 - Check how long certificates are valid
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
echo " Validating Question 14: Check how long certificates are valid"
echo "======================================"

check "/course/14/expiration exists" test -s /course/14/expiration
check "Expiration date matches /etc/kubernetes/pki/apiserver.crt" \
  bash -c 'EXP=$(openssl x509 -noout -enddate -in /etc/kubernetes/pki/apiserver.crt | cut -d= -f2 | norm); grep -qF "$EXP" <(norm < /course/14/expiration)'
check "/course/14/kubeadm-renew-certs.sh exists" test -s /course/14/kubeadm-renew-certs.sh
check "Contains 'kubeadm certs renew apiserver'" \
  bash -c 'grep -qE "kubeadm\s+certs\s+renew\s+apiserver(\s|$)" /course/14/kubeadm-renew-certs.sh'
check "Does not renew 'all' or other certs instead" \
  bash -c '! grep -qE "renew\s+(all|apiserver-)" /course/14/kubeadm-renew-certs.sh'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
