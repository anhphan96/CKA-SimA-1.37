# Question 19 | Preview Question 2 | Kube-Proxy iptables
#
# You're asked to confirm that kube-proxy is running correctly. For this perform
# the following in Namespace project-hamster:
#
# Task
# 1. Create Pod p2-pod with image nginx:1-alpine
# 2. Create Service p2-service which exposes the Pod internally in the cluster on
#    port 3000->80
# 3. Write the iptables rules of the controlplane node belonging to the created
#    Service p2-service into file /course/p2/iptables.txt
# 4. Delete the Service and confirm that the iptables rules are gone again
#
# Documentation Reference
# https://kubernetes.io/docs/concepts/services-networking/service/
# https://kubernetes.io/docs/reference/command-line-tools-reference/kube-proxy/
