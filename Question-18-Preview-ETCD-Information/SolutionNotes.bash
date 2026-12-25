kubectl -n kube-system get pod | grep etcd           # static Pod
ls /etc/kubernetes/manifests/
grep -E -- '--(key-file|cert-file|client-cert-auth)=' /etc/kubernetes/manifests/etcd.yaml
#   --cert-file=/etc/kubernetes/pki/etcd/server.crt
#   --client-cert-auth=true
#   --key-file=/etc/kubernetes/pki/etcd/server.key

openssl x509 -noout -text -in /etc/kubernetes/pki/etcd/server.crt | grep Validity -A2

cat > /course/p1/etcd-info.txt <<EOF
Server private key location: /etc/kubernetes/pki/etcd/server.key
Server certificate expiration date: $(openssl x509 -noout -enddate -in /etc/kubernetes/pki/etcd/server.crt | cut -d= -f2)
Is client certificate authentication enabled: yes
EOF
cat /course/p1/etcd-info.txt
