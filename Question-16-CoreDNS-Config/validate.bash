#!/bin/bash
# Validation script for Question 16 - Update CoreDNS Configuration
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
echo " Validating Question 16: Update CoreDNS Configuration"
echo "======================================"

B=/course/16/coredns_backup.yaml
export B

check "Backup $B exists" test -s "$B"
check "Backup is the ConfigMap kube-system/coredns" \
  bash -c 'grep -qE "^kind: ConfigMap" "$B" && grep -qE "^\s+name: coredns\s*$" "$B" && grep -qE "^\s+namespace: kube-system\s*$" "$B"'
check "Backup holds the ORIGINAL config (no custom-domain)" \
  bash -c 'grep -q "Corefile" "$B" && grep -qE "kubernetes .*cluster.local" "$B" && ! grep -q "custom-domain" "$B"'
check "Backup is valid YAML for kubectl (dry-run)" \
  kubectl apply --dry-run=client -f "$B"
check "Live CoreDNS config serves custom-domain AND cluster.local in the kubernetes plugin" \
  bash -c 'kubectl -n kube-system get cm coredns -o jsonpath="{.data.Corefile}" | grep -E "^\s*kubernetes " | grep -w custom-domain | grep -qw cluster.local'
check "CoreDNS Deployment is Available" \
  kubectl -n kube-system rollout status deploy coredns --timeout=$((FAIL ? 3 : 60))s

kubectl delete pod q16-dns-test --ignore-not-found --force --grace-period=0 >/dev/null 2>&1
kubectl run q16-dns-test --image=busybox:1 --restart=Never -- sh -c 'sleep 300' >/dev/null 2>&1
kubectl wait pod q16-dns-test --for=condition=Ready --timeout=$((FAIL ? 3 : 90))s >/dev/null 2>&1

check "nslookup kubernetes.default.svc.cluster.local resolves" \
  timeout --foreground $((FAIL ? 3 : 40)) bash -c 'until kubectl exec q16-dns-test -- nslookup kubernetes.default.svc.cluster.local 2>/dev/null | grep -q "^Name:" ; do sleep 3; done'
check "nslookup kubernetes.default.svc.custom-domain resolves" \
  timeout --foreground $((FAIL ? 3 : 40)) bash -c 'until kubectl exec q16-dns-test -- nslookup kubernetes.default.svc.custom-domain 2>/dev/null | grep -q "^Name:" ; do sleep 3; done'

kubectl delete pod q16-dns-test --force --grace-period=0 >/dev/null 2>&1

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
