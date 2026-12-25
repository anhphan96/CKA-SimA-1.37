#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
kubectl create ns project-c13 --dry-run=client -o yaml | kubectl apply -f -

mkdeploy() {  # name replicas cpu memory   (cpu empty -> no resources at all)
  local NAME=$1 REPLICAS=$2 CPU=$3 MEM=$4 RES
  if [[ -n "$CPU" ]]; then
    RES="resources: {requests: {cpu: $CPU, memory: $MEM}}"
  else
    RES="resources: {}"
  fi
  kubectl apply -f - <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: $NAME
  namespace: project-c13
spec:
  replicas: $REPLICAS
  selector:
    matchLabels:
      app: $NAME
  template:
    metadata:
      labels:
        app: $NAME
    spec:
      containers:
      - name: c
        image: registry.k8s.io/pause:3.10
        $RES
EOF
}

mkdeploy c13-2x3-api          3 10m 20Mi
mkdeploy c13-2x3-web          6 10m 10Mi
mkdeploy c13-3cc-data         3 5m  10Mi
mkdeploy c13-3cc-runner-heavy 3 ""  ""
mkdeploy c13-3cc-web          4 10m 10Mi

mkdir -p /course/4
kubectl -n project-c13 wait deploy --all --for=condition=Available --timeout=180s || true
echo "[OK] Question 4 lab setup complete."
