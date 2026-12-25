find /etc/kubernetes/pki | grep apiserver
openssl x509 -noout -text -in /etc/kubernetes/pki/apiserver.crt | grep Validity -A2
#   Not After : Oct 29 14:19:27 2026 GMT
openssl x509 -noout -enddate -in /etc/kubernetes/pki/apiserver.crt | cut -d= -f2 > /course/14/expiration
cat /course/14/expiration

kubeadm certs check-expiration | grep apiserver   # same date

echo "kubeadm certs renew apiserver" > /course/14/kubeadm-renew-certs.sh
