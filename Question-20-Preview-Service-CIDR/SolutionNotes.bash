kubectl run check-ip --image=httpd:2-alpine
kubectl expose pod check-ip --name check-ip-service --port 80
kubectl get svc check-ip-service           # e.g. 10.97.6.41

vim /etc/kubernetes/manifests/kube-apiserver.yaml
#   - --service-cluster-ip-range=11.96.0.0/12
watch crictl ps                            # wait for kube-apiserver restart
vim /etc/kubernetes/manifests/kube-controller-manager.yaml
#   - --service-cluster-ip-range=11.96.0.0/12

kubectl get servicecidr
cat <<'EOF' | kubectl apply -f -
apiVersion: networking.k8s.io/v1
kind: ServiceCIDR
metadata:
  name: svc-cidr-new
spec:
  cidrs:
  - 11.96.0.0/12
EOF
kubectl delete servicecidr kubernetes --wait=false   # stays Terminating while old IPs exist
kubectl get servicecidr

kubectl expose pod check-ip --name check-ip-service2 --port 80
kubectl get svc                             # check-ip-service2 -> 11.x.x.x
