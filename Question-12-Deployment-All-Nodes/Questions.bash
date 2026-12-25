# Question 12 | Deployment on all Nodes
#
# Implement the following in Namespace project-tiger:
#
# Task
# 1. Create a Deployment named deploy-important with 3 replicas
# 2. The Deployment and its Pods should have label id=very-important
# 3. First container named container1 with image nginx:1-alpine
# 4. Second container named container2 with image registry.k8s.io/pause:3.10
# 5. There should only ever be one Pod of that Deployment running on one worker
#    node, use topologyKey: kubernetes.io/hostname for this
#
# Note (Killercoda): the simulator has two worker nodes (result 2/3 Ready).
# Killercoda has one worker node (node01), so the expected result here is
# 1/3 Ready and two Pods Pending.
#
# Documentation Reference
# https://kubernetes.io/docs/concepts/scheduling-eviction/assign-pod-node/#inter-pod-affinity-and-anti-affinity
# https://kubernetes.io/docs/concepts/scheduling-eviction/topology-spread-constraints/
