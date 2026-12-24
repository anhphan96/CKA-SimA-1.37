#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
echo "Creating /course/1/kubeconfig with three contexts..."
mkdir -p /course/1
WORK=$(mktemp -d)
cd "$WORK"

SERVER=$(kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}')
KC=/course/1/kubeconfig
rm -f "$KC"

kubectl --kubeconfig "$KC" config set-cluster kubernetes --server="$SERVER" \
  --certificate-authority=/etc/kubernetes/pki/ca.crt --embed-certs=true >/dev/null

for USER in admin account-0027 account-0028; do
  openssl req -new -newkey rsa:2048 -nodes -keyout "$USER.key" \
    -subj "/CN=${USER}@internal" -out "$USER.csr" 2>/dev/null
  openssl x509 -req -in "$USER.csr" -CA /etc/kubernetes/pki/ca.crt -CAkey /etc/kubernetes/pki/ca.key \
    -CAcreateserial -days 500 -out "$USER.crt" 2>/dev/null
  kubectl --kubeconfig "$KC" config set-credentials "${USER}@internal" \
    --client-certificate="$USER.crt" --client-key="$USER.key" --embed-certs=true >/dev/null
done

kubectl --kubeconfig "$KC" config set-context cluster-admin --cluster=kubernetes --user=admin@internal >/dev/null
kubectl --kubeconfig "$KC" config set-context cluster-w100  --cluster=kubernetes --user=account-0027@internal >/dev/null
kubectl --kubeconfig "$KC" config set-context cluster-w200  --cluster=kubernetes --user=account-0028@internal >/dev/null
kubectl --kubeconfig "$KC" config use-context cluster-w200 >/dev/null

cd / && rm -rf "$WORK"
echo "[OK] Question 1 lab setup complete. File: $KC"
