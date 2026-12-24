#!/bin/bash
# Validation script for Question 5 - Kustomize configure HPA Autoscaler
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
echo " Validating Question 5: Kustomize configure HPA Autoscaler"
echo "======================================"

D=/course/5/api-gateway
hpa() { kubectl -n "api-gateway-$1" get hpa api-gateway -o jsonpath="$2"; }
export -f hpa

for ENV in base staging prod; do
  check "kustomize build of '$ENV' contains no ConfigMap horizontal-scaling-config" \
    bash -c "kubectl kustomize $D/$ENV >/tmp/q5-$ENV.yaml && ! grep -q horizontal-scaling-config /tmp/q5-$ENV.yaml"
done

check "kustomize build of 'staging' contains HPA api-gateway (maxReplicas 4)" \
  bash -c "kubectl kustomize $D/staging | grep -q 'kind: HorizontalPodAutoscaler' && kubectl kustomize $D/staging | grep -q 'maxReplicas: 4'"

check "kustomize build of 'prod' contains HPA api-gateway (maxReplicas 6)" \
  bash -c "kubectl kustomize $D/prod | grep -q 'kind: HorizontalPodAutoscaler' && kubectl kustomize $D/prod | grep -q 'maxReplicas: 6'"

for ENV in staging prod; do
  check "[$ENV] ConfigMap horizontal-scaling-config deleted from cluster" \
    bash -c "! kubectl -n api-gateway-$ENV get cm horizontal-scaling-config"
  check "[$ENV] HPA api-gateway exists" \
    kubectl -n api-gateway-$ENV get hpa api-gateway
  check "[$ENV] HPA targets Deployment api-gateway" \
    bash -c "[[ \"\$(hpa $ENV '{.spec.scaleTargetRef.kind}/{.spec.scaleTargetRef.name}')\" == 'Deployment/api-gateway' ]]"
  check "[$ENV] HPA minReplicas is 2" \
    bash -c "[[ \"\$(hpa $ENV '{.spec.minReplicas}')\" == '2' ]]"
  check "[$ENV] HPA CPU target averageUtilization 50" \
    bash -c "[[ \"\$(hpa $ENV '{.spec.metrics[?(@.resource.name==\"cpu\")].resource.target.averageUtilization}')\" == '50' ]]"
done

check "[staging] HPA maxReplicas is 4" \
  bash -c "[[ \"\$(hpa staging '{.spec.maxReplicas}')\" == '4' ]]"
check "[prod] HPA maxReplicas is 6" \
  bash -c "[[ \"\$(hpa prod '{.spec.maxReplicas}')\" == '6' ]]"
rm -f /tmp/q5-*.yaml

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
