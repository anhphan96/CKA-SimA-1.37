#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
WORKER=${WORKER:-node01}
SSH="ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10"

kubectl get node "$WORKER" >/dev/null 2>&1 || { echo "Worker $WORKER not found in cluster" >&2; exit 1; }

CP_VER=$(kubectl get node "$(hostname)" -o jsonpath='{.status.nodeInfo.kubeletVersion}' 2>/dev/null || \
         kubectl version -o json | python3 -c 'import sys,json;print(json.load(sys.stdin)["serverVersion"]["gitVersion"])')
MINOR=$(echo "$CP_VER" | cut -d. -f2)
PREV=$((MINOR - 1))
echo "Controlplane version: $CP_VER -> downgrading $WORKER kubelet/kubectl to v1.$PREV.x"
echo "$WORKER" > "$STATE_DIR/q8-worker"

echo "Draining $WORKER..."
kubectl drain "$WORKER" --ignore-daemonsets --delete-emptydir-data --force --timeout=120s || true

# reset BEFORE deleting the Node object: the CNI agent (Cilium) on the worker must
# still be running, otherwise kubeadm reset hangs while tearing down pod sandboxes
$SSH "$WORKER" bash -s <<'EOF'
timeout 120 kubeadm reset -f >/dev/null 2>&1 || pkill -f "kubeadm reset" || true
systemctl stop kubelet || true
# make sure no old kubelet credentials survive (else the node re-registers by itself)
rm -rf /etc/kubernetes/kubelet.conf /etc/kubernetes/bootstrap-kubelet.conf /etc/kubernetes/pki \
       /var/lib/kubelet/config.yaml /var/lib/kubelet/pki /var/lib/kubelet/kubeadm-flags.env
EOF
kubectl delete node "$WORKER" --wait=false

$SSH "$WORKER" PREV="$PREV" bash -s <<'EOF'
set -e
export DEBIAN_FRONTEND=noninteractive
mkdir -p /etc/apt/keyrings
curl -fsSL "https://pkgs.k8s.io/core:/stable:/v1.${PREV}/deb/Release.key" \
  | gpg --dearmor --yes -o /etc/apt/keyrings/kubernetes-prev-apt-keyring.gpg
echo "deb [signed-by=/etc/apt/keyrings/kubernetes-prev-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.${PREV}/deb/ /" \
  > /etc/apt/sources.list.d/kubernetes-prev.list
apt-get update -qq
OLD=$(apt-cache madison kubelet | awk '{print $3}' | grep "^1\.${PREV}\." | head -1)
apt-mark unhold kubelet kubectl >/dev/null 2>&1 || true
apt-get install -y -qq --allow-downgrades --allow-change-held-packages kubelet="$OLD" kubectl="$OLD" >/dev/null
apt-mark hold kubelet kubectl >/dev/null
systemctl restart kubelet || true
echo "Worker now: $(kubelet --version)  (not joined)"
EOF

sleep 5
if kubectl get node "$WORKER" >/dev/null 2>&1; then
  echo "WARNING: $WORKER re-registered unexpectedly" >&2
fi
echo "[OK] Question 8 lab setup complete."
echo "   - $WORKER is NOT part of the cluster and runs an older kubelet/kubectl"
