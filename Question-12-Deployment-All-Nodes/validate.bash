#!/bin/bash
# Validation script for Question 12 - Deployment on all Nodes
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
echo " Validating Question 12: Deployment on all Nodes"
echo "======================================"

dp() { kubectl -n project-tiger get deploy deploy-important -o jsonpath="$1"; }
export -f dp

check "Deployment 'deploy-important' exists" kubectl -n project-tiger get deploy deploy-important
check "replicas is 3" bash -c '[[ "$(dp "{.spec.replicas}")" == "3" ]]'
check "Deployment has label id=very-important" bash -c '[[ "$(dp "{.metadata.labels.id}")" == "very-important" ]]'
check "Pod template has label id=very-important" bash -c '[[ "$(dp "{.spec.template.metadata.labels.id}")" == "very-important" ]]'
check "container1 uses nginx:1-alpine" \
  bash -c '[[ "$(dp "{.spec.template.spec.containers[0].name}={.spec.template.spec.containers[0].image}")" == "container1=nginx:1-alpine" ]]'
check "container2 uses registry.k8s.io/pause:3.10" \
  bash -c '[[ "$(dp "{.spec.template.spec.containers[1].name}={.spec.template.spec.containers[1].image}")" == "container2=registry.k8s.io/pause:3.10" ]]'
check "podAntiAffinity or topologySpreadConstraints uses topologyKey kubernetes.io/hostname" \
  bash -c 'dp "{.spec.template.spec.affinity.podAntiAffinity.requiredDuringSchedulingIgnoredDuringExecution[*].topologyKey} {.spec.template.spec.topologySpreadConstraints[*].topologyKey}" | grep -qw kubernetes.io/hostname'
check "Running Pods == number of worker nodes" \
  timeout --foreground $((FAIL ? 3 : 60)) bash -c 'W=$(kubectl get nodes -l "!node-role.kubernetes.io/control-plane" --no-headers | wc -l); until [[ "$(kubectl -n project-tiger get pod -l id=very-important --field-selector=status.phase=Running --no-headers 2>/dev/null | wc -l)" == "$W" ]]; do sleep 3; done'
check "Never two Pods of the Deployment on the same node" \
  bash -c '[[ -z "$(kubectl -n project-tiger get pod -l id=very-important -o jsonpath="{range .items[*]}{.spec.nodeName}{\"\n\"}{end}" | sed "/^$/d" | sort | uniq -d)" ]]'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
