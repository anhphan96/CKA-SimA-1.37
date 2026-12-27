#!/bin/bash
# Validation script for Question 2 - CRD, Helm, cert-manager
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
echo " Validating Question 2: CRD, Helm, cert-manager"
echo "======================================"

check "Namespace 'cert-manager' exists" \
  kubectl get ns cert-manager

check "Helm release 'cert-manager' is deployed in namespace 'cert-manager'" \
  bash -c 'helm -n cert-manager status cert-manager | grep -q "STATUS: deployed"'

check "Release uses chart jetstack/cert-manager" \
  bash -c 'helm -n cert-manager list -o json | python3 -c "import sys,json; r=[x for x in json.load(sys.stdin) if x[\"name\"]==\"cert-manager\"]; sys.exit(0 if r and r[0][\"chart\"].startswith(\"cert-manager-\") else 1)"'

if ! helm -n cert-manager status cert-manager >/dev/null 2>&1; then
  echo "    helm releases found (the release NAME must be cert-manager):"
  helm list -A 2>/dev/null | sed 's/^/      /'
fi

check "CRD clusterissuers.cert-manager.io exists (crds.enabled=true)" \
  kubectl get crd clusterissuers.cert-manager.io

check "cert-manager Deployments are Available" \
  kubectl -n cert-manager wait deploy --all --for=condition=Available --timeout=$((FAIL ? 3 : 10))s

check "/course/2/cluster-issuer.yaml contains crlDistributionPoints http://example.com/crl" \
  bash -c 'grep -q crlDistributionPoints /course/2/cluster-issuer.yaml && grep -q "http://example.com/crl" /course/2/cluster-issuer.yaml'

check "ClusterIssuer 'course-issuer' has crlDistributionPoints [http://example.com/crl]" \
  bash -c '[[ "$(kubectl get clusterissuer course-issuer -o jsonpath="{.spec.selfSigned.crlDistributionPoints[*]}")" == "http://example.com/crl" ]]'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
