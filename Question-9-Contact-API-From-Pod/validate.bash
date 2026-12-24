#!/bin/bash
# Validation script for Question 9 - Contact K8s API from inside Pod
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
echo " Validating Question 9: Contact K8s API from inside Pod"
echo "======================================"

check "Pod 'api-contact' exists in project-swan" \
  kubectl -n project-swan get pod api-contact
check "Pod uses image nginx:1-alpine" \
  bash -c '[[ "$(kubectl -n project-swan get pod api-contact -o jsonpath="{.spec.containers[0].image}")" == "nginx:1-alpine" ]]'
check "Pod uses ServiceAccount secret-reader" \
  bash -c '[[ "$(kubectl -n project-swan get pod api-contact -o jsonpath="{.spec.serviceAccountName}")" == "secret-reader" ]]'
check "Pod is Running" \
  bash -c '[[ "$(kubectl -n project-swan get pod api-contact -o jsonpath="{.status.phase}")" == "Running" ]]'
check "/course/9/result.json is valid JSON" \
  python3 -c 'import json; json.load(open("/course/9/result.json"))'
check "result.json is a SecretList (authenticated, not a 403 Status)" \
  python3 -c 'import json,sys; sys.exit(0 if json.load(open("/course/9/result.json")).get("kind")=="SecretList" else 1)'
check "result.json contains Secret 'read-me' from project-swan" \
  python3 -c 'import json,sys; d=json.load(open("/course/9/result.json")); sys.exit(0 if any(i["metadata"]["name"]=="read-me" and i["metadata"]["namespace"]=="project-swan" for i in d["items"]) else 1)'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
