#!/bin/bash
# Cleanup script for Question 16 - Update CoreDNS Configuration
set -uo pipefail
echo "Cleaning up Question 16: Update CoreDNS Configuration..."

ORIG=/root/.cka-sima/q16-coredns-original.yaml
if [[ -f "$ORIG" ]]; then
  python3 - "$ORIG" <<'EOF' > /tmp/q16-restore.yaml
import sys, re
# drop resourceVersion/uid so the object can be replaced
txt = open(sys.argv[1]).read()
txt = re.sub(r'^\s+(resourceVersion|uid|creationTimestamp):.*\n', '', txt, flags=re.M)
print(txt)
EOF
  kubectl replace -f /tmp/q16-restore.yaml --force >/dev/null && echo "CoreDNS ConfigMap restored"
  kubectl -n kube-system rollout restart deploy coredns
  rm -f "$ORIG" /tmp/q16-restore.yaml
fi
kubectl delete pod bb q16-dns-test --ignore-not-found --force --grace-period=0 2>/dev/null
rm -rf /course/16

echo "[OK] Question 16 cleanup complete"
