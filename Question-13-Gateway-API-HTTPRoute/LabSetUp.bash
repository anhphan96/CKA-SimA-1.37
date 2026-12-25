#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
GW_API_VERSION=v1.2.1
NGF_VERSION=v1.6.2

echo "Installing Gateway API CRDs $GW_API_VERSION..."
kubectl apply --server-side -f https://github.com/kubernetes-sigs/gateway-api/releases/download/$GW_API_VERSION/standard-install.yaml >/dev/null

echo "Installing NGINX Gateway Fabric $NGF_VERSION (NodePort)..."
kubectl apply --server-side -f https://raw.githubusercontent.com/nginx/nginx-gateway-fabric/$NGF_VERSION/deploy/crds.yaml >/dev/null
kubectl apply -f https://raw.githubusercontent.com/nginx/nginx-gateway-fabric/$NGF_VERSION/deploy/nodeport/deploy.yaml >/dev/null
kubectl -n nginx-gateway patch svc nginx-gateway --type=json -p '[
  {"op":"replace","path":"/spec/externalTrafficPolicy","value":"Cluster"},
  {"op":"add","path":"/spec/ports/0/nodePort","value":30080}]' >/dev/null
kubectl -n nginx-gateway rollout status deploy nginx-gateway --timeout=240s

kubectl create ns project-r500 --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -f - <<'EOF'
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: main
  namespace: project-r500
spec:
  gatewayClassName: nginx
  listeners:
  - name: http
    port: 80
    protocol: HTTP
    allowedRoutes:
      namespaces:
        from: Same
EOF

for APP in desktop mobile; do
  TEXT="Web $(tr '[:lower:]' '[:upper:]' <<< "${APP:0:1}")${APP:1} App"
  kubectl apply -f - <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web-$APP
  namespace: project-r500
spec:
  replicas: 1
  selector:
    matchLabels:
      app: web-$APP
  template:
    metadata:
      labels:
        app: web-$APP
    spec:
      containers:
      - name: echo
        image: hashicorp/http-echo:0.2.3
        args: ["-text=$TEXT", "-listen=:5678"]
        ports:
        - containerPort: 5678
---
apiVersion: v1
kind: Service
metadata:
  name: web-$APP
  namespace: project-r500
spec:
  selector:
    app: web-$APP
  ports:
  - port: 80
    targetPort: 5678
EOF
done

mkdir -p /course/13
cat > /course/13/ingress.yaml <<'EOF'
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: traffic-director
spec:
  ingressClassName: nginx
  rules:
    - host: r500.gateway
      http:
        paths:
          - backend:
              service:
                name: web-desktop
                port:
                  number: 80
            path: /desktop
            pathType: Prefix
          - backend:
              service:
                name: web-mobile
                port:
                  number: 80
            path: /mobile
            pathType: Prefix
EOF

NODE_IP=$(kubectl get node "$(hostname)" -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}')
sed -i '/r500\.gateway/d' /etc/hosts
echo "$NODE_IP r500.gateway" >> /etc/hosts

kubectl -n project-r500 wait deploy --all --for=condition=Available --timeout=180s
kubectl -n project-r500 wait gateway main --for=condition=Programmed --timeout=120s || true
echo "curl r500.gateway:30080 ->"; curl -s -m 5 r500.gateway:30080 | head -3 || true
echo "[OK] Question 13 lab setup complete. (404 above is expected: no routes yet)"
