kubectl -n project-hamster run p2-pod --image=nginx:1-alpine
kubectl -n project-hamster expose pod p2-pod --name p2-service --port 3000 --target-port 80
kubectl -n project-hamster get pod,svc,endpointslice -o wide

### A) cluster with kube-proxy (exam / killer.sh)
crictl ps | grep kube-proxy
crictl logs "$(crictl ps --name kube-proxy -q | head -1)" 2>&1 | grep -i proxier
iptables-save | grep p2-service
iptables-save | grep p2-service > /course/p2/iptables.txt
kubectl -n project-hamster delete svc p2-service
iptables-save | grep p2-service          # nothing anymore

### B) Killercoda (Cilium kube-proxy replacement, no kube-proxy)
SVC_IP=$(kubectl -n project-hamster get svc p2-service -o jsonpath='{.spec.clusterIP}')
kubectl -n kube-system exec ds/cilium -c cilium-agent -- cilium-dbg service list \
  | grep -A3 "$SVC_IP:3000" > /course/p2/iptables.txt
cat /course/p2/iptables.txt              # 10.x.x.x:3000/TCP  ClusterIP  1 => <PodIP>:80/TCP (active)
kubectl -n project-hamster delete svc p2-service
kubectl -n kube-system exec ds/cilium -c cilium-agent -- cilium-dbg service list | grep "$SVC_IP:3000"   # gone
