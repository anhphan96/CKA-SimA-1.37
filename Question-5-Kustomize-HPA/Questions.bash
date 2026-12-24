# Question 5 | Kustomize configure HPA Autoscaler
#
# Previously the application api-gateway used some external autoscaler which
# should now be replaced with a HorizontalPodAutoscaler (HPA). The application
# has been deployed to Namespaces api-gateway-staging and api-gateway-prod like this:
#
#   kubectl kustomize /course/5/api-gateway/staging | kubectl apply -f -
#   kubectl kustomize /course/5/api-gateway/prod | kubectl apply -f -
#
# Using the Kustomize config at /course/5/api-gateway do the following:
#
# Task
# 1. Remove the ConfigMap horizontal-scaling-config completely
# 2. Add HPA named api-gateway for the Deployment api-gateway with min 2 and max 4
#    replicas. It should scale at 50% average CPU utilisation
# 3. In prod the HPA should have max 6 replicas
# 4. Apply your changes for staging and prod so they're reflected in the cluster
#
# Documentation Reference
# https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/
# https://kubernetes.io/docs/tasks/manage-kubernetes-objects/kustomization/
