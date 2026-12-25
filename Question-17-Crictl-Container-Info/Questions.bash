# Question 17 | Find Container of Pod and check info
#
# Task
# In Namespace project-tiger create a Pod named tigers-reunite of image
# httpd:2-alpine with labels pod=container and container=pod. Find out on which
# node the Pod is scheduled. Ssh into that node and find the containerd container
# belonging to that Pod.
#
# Using command crictl:
# 1. Write the ID of the container and the info.runtimeType into
#    /course/17/pod-container.txt (on the controlplane)
# 2. Write the logs of the container into /course/17/pod-container.log
#    (on the controlplane)
#
# Note: You can connect to the worker node using: ssh node01
#
# Documentation Reference
# https://kubernetes.io/docs/tasks/debug/debug-cluster/crictl/
