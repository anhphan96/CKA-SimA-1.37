# Question 14 | Check how long certificates are valid
#
# Perform some tasks on cluster certificates:
#
# Task
# 1. Check how long the kube-apiserver server certificate is valid using openssl
#    or cfssl. Write the expiration date into /course/14/expiration. Run the
#    kubeadm command to list the expiration dates and confirm both methods show
#    the same one
# 2. Write the kubeadm command that would renew the kube-apiserver certificate
#    into /course/14/kubeadm-renew-certs.sh
#
# Documentation Reference
# https://kubernetes.io/docs/tasks/administer-cluster/kubeadm/kubeadm-certs/
