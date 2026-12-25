#!/bin/bash
# Cleanup for Question 8: bring the worker back to the controlplane version and make sure it is joined,
# so the next questions start with a complete cluster (also when the question was skipped).
set -uo pipefail
echo "Cleaning up Question 8: Update Kubernetes Version and join cluster..."
WORKER=$(cat /root/.cka-sima/q8-worker 2>/dev/null || true)
if [[ -z "$WORKER" ]]; then
  echo "Question 8 was not set up - nothing to do"
  echo "[OK] Question 8 cleanup complete"
  exit 0
fi
SSH="ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10"
CPV=$(kubectl get node "$(hostname)" -o jsonpath='{.status.nodeInfo.kubeletVersion}')   # e.g. v1.37.1
JOINED=no; kubectl get node "$WORKER" >/dev/null 2>&1 && JOINED=yes
WV=$($SSH "$WORKER" "kubelet --version 2>/dev/null | awk '{print \$2}'" 2>/dev/null || true)
echo "controlplane=$CPV  $WORKER kubelet=$WV joined=$JOINED"

if [[ "$WV" != "$CPV" || "$JOINED" == "no" ]]; then
  JOIN=""
  [[ "$JOINED" == "no" ]] && JOIN=$(kubeadm token create --print-join-command)
  # the join command contains spaces: quote it for the remote shell
  $SSH "$WORKER" "CPV=$CPV JOIN=$(printf '%q' "$JOIN") bash -s" <<'EOF'
set -u
export DEBIAN_FRONTEND=noninteractive
V=${CPV#v}
rm -f /etc/apt/sources.list.d/kubernetes-prev.list /etc/apt/keyrings/kubernetes-prev-apt-keyring.gpg
if [[ "$(kubelet --version 2>/dev/null | awk '{print $2}')" != "$CPV" || "$(kubectl version --client 2>/dev/null | awk '/Client Version/{print $3}')" != "$CPV" ]]; then
  DONE=""
  if dpkg -S "$(command -v kubelet)" >/dev/null 2>&1; then
    apt-get update -qq >/dev/null 2>&1 || true
    PKG=$(apt-cache madison kubelet | awk '{print $3}' | grep "^${V}-" | sed -n 1p)
    if [[ -n "$PKG" ]]; then
      apt-mark unhold kubelet kubectl >/dev/null 2>&1 || true
      apt-get install -y -qq --allow-downgrades --allow-change-held-packages kubelet="$PKG" kubectl="$PKG" >/dev/null && DONE=apt
      apt-mark hold kubelet kubectl >/dev/null 2>&1 || true
    fi
  fi
  if [[ -z "$DONE" ]]; then
    case "$(uname -m)" in aarch64|arm64) A=arm64;; *) A=amd64;; esac
    for b in kubelet kubectl; do
      P=$(command -v $b || echo /usr/bin/$b)
      curl -fsSLo "/tmp/$b.$CPV" "https://dl.k8s.io/release/$CPV/bin/linux/$A/$b" && install -m 0755 "/tmp/$b.$CPV" "$P"
      rm -f "/tmp/$b.$CPV"
    done
    DONE=binary
  fi
  echo "kubelet/kubectl restored to $CPV ($DONE)"
fi
systemctl daemon-reload
if [[ -n "$JOIN" ]]; then
  timeout 120 kubeadm reset -f >/dev/null 2>&1 || true
  timeout 180 $JOIN >/dev/null && echo "joined the cluster again"
else
  systemctl restart kubelet
fi
EOF
  timeout 240 bash -c "until kubectl get node '$WORKER' 2>/dev/null | grep -qw Ready; do sleep 5; done" \
    && echo "$WORKER is Ready" || echo "WARNING: $WORKER is not Ready yet"
  kubectl uncordon "$WORKER" >/dev/null 2>&1 || true
fi
rm -f /root/.cka-sima/q8-worker
echo "[OK] Question 8 cleanup complete"
