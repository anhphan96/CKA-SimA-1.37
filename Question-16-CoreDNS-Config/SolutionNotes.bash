kubectl -n kube-system get deploy,pod | grep coredns
kubectl -n kube-system get cm coredns -o yaml > /course/16/coredns_backup.yaml

kubectl -n kube-system edit cm coredns
#   kubernetes cluster.local in-addr.arpa ip6.arpa {
# ->
#   kubernetes custom-domain cluster.local in-addr.arpa ip6.arpa {

kubectl -n kube-system rollout restart deploy coredns
kubectl -n kube-system get pod | grep coredns     # Running, no errors

kubectl run bb --image=busybox:1 -- sh -c 'sleep 1d'
kubectl exec -it bb -- nslookup kubernetes.default.svc.custom-domain
kubectl exec -it bb -- nslookup kubernetes.default.svc.cluster.local
kubectl delete pod bb --force --grace-period=0

# Recover from backup if needed:
#   kubectl diff -f /course/16/coredns_backup.yaml
#   kubectl delete -f /course/16/coredns_backup.yaml && kubectl apply -f /course/16/coredns_backup.yaml
#   kubectl -n kube-system rollout restart deploy coredns
