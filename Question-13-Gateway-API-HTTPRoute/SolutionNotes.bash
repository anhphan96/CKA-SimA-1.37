kubectl get crd | grep gateway
kubectl get gateway -A
kubectl get gatewayclass
kubectl -n project-r500 get gateway main -o yaml
curl r500.gateway:30080          # 404, no routes yet
cat /course/13/ingress.yaml

cat > 13.yaml <<'EOF'
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: traffic-director
  namespace: project-r500
spec:
  parentRefs:
    - name: main
  hostnames:
    - "r500.gateway"
  rules:
    - matches:
        - path:
            type: PathPrefix
            value: /desktop
      backendRefs:
        - name: web-desktop
          port: 80
    - matches:
        - path:
            type: PathPrefix
            value: /mobile
      backendRefs:
        - name: web-mobile
          port: 80
    # /auto + header (path AND header in the SAME match entry)
    - matches:
        - path:
            type: PathPrefix
            value: /auto
          headers:
          - type: Exact
            name: user-agent
            value: mobile
      backendRefs:
        - name: web-mobile
          port: 80
    # /auto catch-all -> desktop
    - matches:
        - path:
            type: PathPrefix
            value: /auto
      backendRefs:
        - name: web-desktop
          port: 80
EOF
kubectl apply -f 13.yaml

curl r500.gateway:30080/desktop                  # Web Desktop App
curl r500.gateway:30080/mobile                   # Web Mobile App
curl r500.gateway:30080/auto -H "User-Agent: mobile"   # Web Mobile App
curl r500.gateway:30080/auto                     # Web Desktop App
