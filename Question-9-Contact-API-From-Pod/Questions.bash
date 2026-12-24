# Question 9 | Contact K8s API from inside Pod
#
# There is ServiceAccount secret-reader in Namespace project-swan.
#
# Task
# 1. Create a Pod of image nginx:1-alpine named api-contact which uses this
#    ServiceAccount.
# 2. Exec into the Pod and use curl to manually query all Secrets from the
#    Kubernetes API.
# 3. Write the result into file /course/9/result.json.
#
# Documentation Reference
# https://kubernetes.io/docs/tasks/run-application/access-api-from-pod/
# https://kubernetes.io/docs/tasks/configure-pod-container/configure-service-account/
