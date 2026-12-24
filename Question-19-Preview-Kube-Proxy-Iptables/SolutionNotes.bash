kubectl -n project-hamster run p2-pod --image=nginx:1-alpine
kubectl -n project-hamster expose pod p2-pod --name p2-service --port 3000 --target-port 80
kubectl -n project-hamster get pod,svc,endpointslice

# optional: kube-proxy uses iptables?
crictl ps | grep kube-proxy
crictl logs "$(crictl ps --name kube-proxy -q | head -1)" 2>&1 | grep -i proxier

iptables-save | grep p2-service
iptables-save | grep p2-service > /course/p2/iptables.txt

kubectl -n project-hamster delete svc p2-service
iptables-save | grep p2-service          # nothing anymore
