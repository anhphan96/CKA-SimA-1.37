kubectl get node                       # controlplane version, e.g. v1.37.1

ssh node01
kubectl version --client; kubelet --version; kubeadm version
kubeadm upgrade node                   # fails: node is not part of the cluster yet

apt-get update
apt-cache madison kubelet | grep 1.37  # pick the exact controlplane version
apt-mark unhold kubelet kubectl
apt-get install -y kubelet=1.37.1-1.1 kubectl=1.37.1-1.1   # use YOUR version
apt-mark hold kubelet kubectl
# (if kubeadm also differs: apt-get install kubeadm=<same version>)
systemctl daemon-reload && systemctl restart kubelet
kubelet --version
exit

# on the controlplane: create a join command
kubeadm token create --print-join-command
#   -> kubeadm join 172.30.1.2:6443 --token abc.def --discovery-token-ca-cert-hash sha256:...

# on node01: run the printed command
ssh node01
kubeadm join "$CP_IP":6443 --token "$TOKEN" --discovery-token-ca-cert-hash "sha256:$HASH"   # paste the printed command
# (if it complains: kubeadm reset -f, then join again)
exit

kubectl get node                       # node01 Ready, same version
