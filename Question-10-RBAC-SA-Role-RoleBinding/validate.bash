#!/bin/bash
# Validation script for Question 10 - RBAC ServiceAccount Role RoleBinding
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
echo " Validating Question 10: RBAC ServiceAccount Role RoleBinding"
echo "======================================"

SA=system:serviceaccount:project-hamster:processor
export SA
can() { [[ "$(kubectl -n "${3:-project-hamster}" auth can-i "$1" "$2" --as "$SA" 2>/dev/null)" == "yes" ]]; }
export -f can

check "ServiceAccount 'processor' exists" kubectl -n project-hamster get sa processor
check "Role 'processor' exists" kubectl -n project-hamster get role processor
check "RoleBinding 'processor' exists" kubectl -n project-hamster get rolebinding processor
check "RoleBinding references Role 'processor'" \
  bash -c '[[ "$(kubectl -n project-hamster get rolebinding processor -o jsonpath="{.roleRef.kind}/{.roleRef.name}")" == "Role/processor" ]]'
check "RoleBinding subject is SA project-hamster:processor" \
  bash -c 'kubectl -n project-hamster get rolebinding processor -o jsonpath="{.subjects[?(@.kind==\"ServiceAccount\")].name}" | grep -qw processor'
check "SA can create secrets"         bash -c 'can create secret'
check "SA can create configmaps"      bash -c 'can create configmap'
check "SA can NOT create pods"        bash -c '! can create pod'
check "SA can NOT delete secrets"     bash -c '! can delete secret'
check "SA can NOT get configmaps"     bash -c '! can get configmap'
check "SA can NOT list secrets"       bash -c '! can list secret'
check "SA can NOT create secrets in namespace default" bash -c '! can create secret default'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
