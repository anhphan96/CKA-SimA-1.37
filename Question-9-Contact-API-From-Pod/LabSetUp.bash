#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
kubectl create ns project-swan --dry-run=client -o yaml | kubectl apply -f -
kubectl -n project-swan create sa secret-reader --dry-run=client -o yaml | kubectl apply -f -

kubectl apply -f - <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: secret-reader
rules:
- apiGroups: [""]
  resources: ["secrets"]
  verbs: ["get", "list"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: secret-reader
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: secret-reader
subjects:
- kind: ServiceAccount
  name: secret-reader
  namespace: project-swan
EOF

kubectl -n project-swan create secret generic read-me \
  --from-literal=token="$(cat /proc/sys/kernel/random/uuid)" --dry-run=client -o yaml | kubectl apply -f -

mkdir -p /course/9
echo "[OK] Question 9 lab setup complete."
