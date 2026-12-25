#!/bin/bash
# Validation script for Question 6 - Storage, PV, PVC, Pod volume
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
echo " Validating Question 6: Storage, PV, PVC, Pod volume"
echo "======================================"

pv() { kubectl get pv safari-pv -o jsonpath="$1"; }
export -f pv

check "PV 'safari-pv' exists" kubectl get pv safari-pv
check "PV capacity is 2Gi" bash -c '[[ "$(pv "{.spec.capacity.storage}")" == "2Gi" ]]'
check "PV accessModes is ReadWriteOnce" bash -c '[[ "$(pv "{.spec.accessModes[*]}")" == "ReadWriteOnce" ]]'
check "PV hostPath is /Volumes/Data" bash -c '[[ "$(pv "{.spec.hostPath.path}")" == "/Volumes/Data" ]]'
check "PV has no storageClassName" bash -c '[[ -z "$(pv "{.spec.storageClassName}")" ]]'

check "PVC 'safari-pvc' exists in project-t230" kubectl -n project-t230 get pvc safari-pvc
check "PVC requests 2Gi ReadWriteOnce" \
  bash -c '[[ "$(kubectl -n project-t230 get pvc safari-pvc -o jsonpath="{.spec.resources.requests.storage} {.spec.accessModes[*]}")" == "2Gi ReadWriteOnce" ]]'
check "PVC has no storageClassName" \
  bash -c '[[ -z "$(kubectl -n project-t230 get pvc safari-pvc -o jsonpath="{.spec.storageClassName}")" ]]'
check "PVC is Bound to safari-pv" \
  bash -c '[[ "$(kubectl -n project-t230 get pvc safari-pvc -o jsonpath="{.status.phase} {.spec.volumeName}")" == "Bound safari-pv" ]]'

check "Deployment 'safari' exists with image httpd:2-alpine" \
  bash -c '[[ "$(kubectl -n project-t230 get deploy safari -o jsonpath="{.spec.template.spec.containers[0].image}")" == "httpd:2-alpine" ]]'
check "Deployment uses PVC safari-pvc as volume" \
  bash -c 'kubectl -n project-t230 get deploy safari -o jsonpath="{.spec.template.spec.volumes[*].persistentVolumeClaim.claimName}" | grep -qw safari-pvc'
check "Volume is mounted at /tmp/safari-data" \
  bash -c 'kubectl -n project-t230 get deploy safari -o jsonpath="{.spec.template.spec.containers[*].volumeMounts[*].mountPath}" | grep -qw /tmp/safari-data'
check "Deployment 'safari' is Available" \
  kubectl -n project-t230 wait deploy safari --for=condition=Available --timeout=$((FAIL ? 3 : 30))s

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
