#!/bin/bash
# Validation script for Question 20 - Preview Change Service CIDR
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
echo " Validating Question 20: Preview Change Service CIDR"
echo "======================================"

in_new_range() {  # 11.96.0.0/12 -> 11.96.0.0 - 11.111.255.255
  local IP=$1 A B
  IFS=. read -r A B _ _ <<< "$IP"
  [[ "$A" == "11" && "$B" -ge 96 && "$B" -le 111 ]]
}
export -f in_new_range

check "Pod 'check-ip' (httpd:2-alpine) exists in default" \
  bash -c '[[ "$(kubectl get pod check-ip -o jsonpath="{.spec.containers[0].image}")" == "httpd:2-alpine" ]]'
check "Service 'check-ip-service' exists (port 80, ClusterIP)" \
  bash -c '[[ "$(kubectl get svc check-ip-service -o jsonpath="{.spec.type} {.spec.ports[0].port}")" == "ClusterIP 80" ]]'
check "kube-apiserver uses --service-cluster-ip-range=11.96.0.0/12" \
  grep -q -- "--service-cluster-ip-range=11.96.0.0/12" /etc/kubernetes/manifests/kube-apiserver.yaml
check "kube-controller-manager uses --service-cluster-ip-range=11.96.0.0/12" \
  grep -q -- "--service-cluster-ip-range=11.96.0.0/12" /etc/kubernetes/manifests/kube-controller-manager.yaml
check "A ServiceCIDR with 11.96.0.0/12 exists" \
  bash -c 'kubectl get servicecidr -o jsonpath="{.items[*].spec.cidrs[*]}" | grep -qw 11.96.0.0/12'
check "Service 'check-ip-service2' exists and selects Pod check-ip" \
  timeout --foreground $((FAIL ? 3 : 60)) bash -c 'until [[ -n "$(kubectl get endpointslice -l kubernetes.io/service-name=check-ip-service2 -o jsonpath="{.items[*].endpoints[*].addresses[*]}")" ]]; do sleep 3; done'
check "check-ip-service2 got an IP from 11.96.0.0/12" \
  bash -c 'in_new_range "$(kubectl get svc check-ip-service2 -o jsonpath="{.spec.clusterIP}")"'
check "check-ip-service kept its old IP (outside the new range)" \
  bash -c '! in_new_range "$(kubectl get svc check-ip-service -o jsonpath="{.spec.clusterIP}")"'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
