#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
kubectl create ns project-snake --dry-run=client -o yaml | kubectl apply -f -

mksts() {  # name port text
  kubectl apply -f - <<EOF
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: $1
  namespace: project-snake
spec:
  serviceName: $1
  replicas: 1
  selector:
    matchLabels:
      app: $1
  template:
    metadata:
      labels:
        app: $1
    spec:
      containers:
      - name: nginx
        image: nginx:1-alpine
        command: ["sh", "-c"]
        args:
        - |
          echo "$3" > /usr/share/nginx/html/index.html
          sed -i 's/80;/$2;/g' /etc/nginx/conf.d/default.conf
          exec nginx -g 'daemon off;'
        ports:
        - containerPort: $2
EOF
}
mksts backend 80   "backend"
mksts db1     1111 "database one"
mksts db2     2222 "database two"
mksts vault   3333 "vault secret storage"

for S in backend db1 db2 vault; do kubectl -n project-snake rollout status sts/$S --timeout=180s; done

CNI=$(kubectl -n kube-system get pods -o jsonpath='{.items[*].metadata.name}' | tr ' ' '\n' | grep -oE 'calico|cilium|canal|weave|flannel' | sort -u | tr '\n' ' ')
echo "CNI detected: ${CNI:-unknown}  (flannel alone does NOT enforce NetworkPolicies)"
echo "[OK] Question 15 lab setup complete."
