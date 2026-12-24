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
# Note (Killercoda): the Killercoda CKA playground runs Cilium WITHOUT kube-proxy,
# so there are no KUBE-SVC iptables rules. In that case do steps 3 and 4 with the
# Cilium service table instead:
#   kubectl -n kube-system exec ds/cilium -c cilium-agent -- cilium-dbg service list
# and write the entry of p2-service (frontend <ClusterIP>:3000/TCP and its backend
# <PodIP>:80/TCP) into /course/p2/iptables.txt.
# The real exam / killer.sh cluster uses kube-proxy in iptables mode.
#
# Documentation Reference
# https://kubernetes.io/docs/concepts/services-networking/service/
# https://kubernetes.io/docs/reference/command-line-tools-reference/kube-proxy/
