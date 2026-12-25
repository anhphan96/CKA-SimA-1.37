#!/bin/bash
# Validation script for Question 15 - NetworkPolicy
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
echo " Validating Question 15: NetworkPolicy"
echo "======================================"

ip() { kubectl -n project-snake get pod "$1" -o jsonpath='{.status.podIP}'; }
export -f ip

check "NetworkPolicy 'np-backend' exists in project-snake" \
  kubectl -n project-snake get networkpolicy np-backend
check "Policy selects Pods with app=backend" \
  bash -c '[[ "$(kubectl -n project-snake get networkpolicy np-backend -o jsonpath="{.spec.podSelector.matchLabels.app}")" == "backend" ]]'
check "policyTypes contains Egress" \
  bash -c 'kubectl -n project-snake get networkpolicy np-backend -o jsonpath="{.spec.policyTypes[*]}" | grep -qw Egress'
check "Egress rules pair db1<->1111 and db2<->2222 (separate rules, no cross combinations)" \
  bash -c 'kubectl -n project-snake get networkpolicy np-backend -o json | python3 -c "
import sys, json
eg = json.load(sys.stdin)[\"spec\"].get(\"egress\", [])
allowed = set()
for r in eg:
    apps  = [t.get(\"podSelector\", {}).get(\"matchLabels\", {}).get(\"app\") for t in r.get(\"to\", [])]
    ports = [p.get(\"port\") for p in r.get(\"ports\", [])]
    if not apps or not ports: sys.exit(1)          # rule without to/ports allows too much
    for a in apps:
        for p in ports: allowed.add((a, int(p)))
sys.exit(0 if allowed == {(\"db1\", 1111), (\"db2\", 2222)} else 1)
"'
check "backend-0 -> db1-0:1111 works" \
  bash -c 'kubectl -n project-snake exec backend-0 -- curl -s -m 5 $(ip db1-0):1111 | grep -q "database one"'
check "backend-0 -> db2-0:2222 works" \
  bash -c 'kubectl -n project-snake exec backend-0 -- curl -s -m 5 $(ip db2-0):2222 | grep -q "database two"'
# flannel alone does not enforce NetworkPolicy: only test blocking if a policy engine is present
if kubectl get ds -A -o name 2>/dev/null | grep -qiE 'calico|cilium|weave|antrea|kube-router'; then
  check "backend-0 -> vault-0:3333 is blocked" \
    bash -c '! kubectl -n project-snake exec backend-0 -- curl -s -m 3 $(ip vault-0):3333'
else
  echo "  SKIP: backend-0 -> vault-0:3333 blocked (this cluster's CNI does not enforce NetworkPolicy)"
fi

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
