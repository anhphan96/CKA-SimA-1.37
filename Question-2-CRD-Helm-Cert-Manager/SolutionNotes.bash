kubectl create ns cert-manager

helm repo list
helm search repo jetstack
helm -n cert-manager install cert-manager jetstack/cert-manager --set crds.enabled=true
helm -n cert-manager ls
kubectl -n cert-manager get pod
kubectl get crd | grep cert-manager

# Which fields exist?
kubectl explain clusterissuer.spec.selfSigned

cat > /course/2/cluster-issuer.yaml <<'EOF'
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: course-issuer
spec:
  selfSigned:
    crlDistributionPoints:
    - http://example.com/crl
EOF

# wait until the webhook is ready, otherwise apply may be rejected
kubectl -n cert-manager wait deploy --all --for=condition=Available --timeout=180s
kubectl apply -f /course/2/cluster-issuer.yaml
kubectl get clusterissuer
