#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
# worker to take out of the cluster: $WORKER, else node01 (Killercoda), else node-02 (iximiuz k8s-omni),
# else the last worker node by name
if [[ -z "${WORKER:-}" ]]; then
  for c in node01 node-02; do kubectl get node "$c" >/dev/null 2>&1 && { WORKER=$c; break; }; done
fi
if [[ -z "${WORKER:-}" ]]; then
  WORKER=$(kubectl get nodes -l '!node-role.kubernetes.io/control-plane' -o name | sort | tail -1 | cut -d/ -f2)
fi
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
DONE=""
# 1) kubelet/kubectl installed from the pkgs.k8s.io apt repo (Killercoda, real exam): downgrade with apt
if dpkg -S "$(command -v kubelet)" >/dev/null 2>&1; then
  mkdir -p /etc/apt/keyrings
  if curl -fsSL "https://pkgs.k8s.io/core:/stable:/v1.${PREV}/deb/Release.key" \
       | gpg --dearmor --yes -o /etc/apt/keyrings/kubernetes-prev-apt-keyring.gpg; then
    echo "deb [signed-by=/etc/apt/keyrings/kubernetes-prev-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.${PREV}/deb/ /" \
      > /etc/apt/sources.list.d/kubernetes-prev.list
    apt-get update -qq || true
    OLD=$(apt-cache madison kubelet | awk '{print $3}' | grep "^1\.${PREV}\." | sed -n 1p)
    if [[ -n "$OLD" ]]; then
      apt-mark unhold kubelet kubectl >/dev/null 2>&1 || true
      apt-get install -y -qq --allow-downgrades --allow-change-held-packages kubelet="$OLD" kubectl="$OLD" >/dev/null && DONE=apt
      apt-mark hold kubelet kubectl >/dev/null 2>&1 || true
    fi
  fi
fi
# 2) otherwise (binaries not from apt, e.g. iximiuz Labs): replace the binaries in place
if [[ -z "$DONE" ]]; then
  V=$(curl -fsSL "https://dl.k8s.io/release/stable-1.${PREV}.txt")
  case "$(uname -m)" in aarch64|arm64) A=arm64;; *) A=amd64;; esac
  for b in kubelet kubectl; do
    P=$(command -v $b || echo /usr/bin/$b)
    curl -fsSLo "/tmp/$b.$V" "https://dl.k8s.io/release/$V/bin/linux/$A/$b"
    install -m 0755 "/tmp/$b.$V" "$P"; rm -f "/tmp/$b.$V"
  done
  DONE=binary
fi
systemctl daemon-reload || true
systemctl restart kubelet || true
echo "Worker now: $(kubelet --version)  (not joined, downgraded via $DONE)"
EOF

sleep 5
if kubectl get node "$WORKER" >/dev/null 2>&1; then
  echo "WARNING: $WORKER re-registered unexpectedly" >&2
fi
echo "[OK] Question 8 lab setup complete."
echo "   - $WORKER is NOT part of the cluster and runs an older kubelet/kubectl"
