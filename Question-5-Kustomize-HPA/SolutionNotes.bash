cd /course/5/api-gateway || exit
kubectl kustomize base       # namespace: NAMESPACE_REPLACE, debug only
kubectl kustomize staging
kubectl kustomize prod

# Step 1: remove the ConfigMap from base/api-gateway.yaml, staging/api-gateway.yaml
#         AND prod/api-gateway.yaml (overlays patch it -> build error otherwise)
vim base/api-gateway.yaml staging/api-gateway.yaml prod/api-gateway.yaml

# Step 2: add the HPA to base/api-gateway.yaml
cat >> base/api-gateway.yaml <<'EOF'
---
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: api-gateway
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: api-gateway
  minReplicas: 2
  maxReplicas: 4
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 50
EOF

# Step 3: prod patch -> maxReplicas 6 (add to prod/api-gateway.yaml)
cat >> prod/api-gateway.yaml <<'EOF'
---
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: api-gateway
spec:
  maxReplicas: 6
EOF

kubectl kustomize staging | grep maxReplicas -B5
kubectl kustomize prod | grep maxReplicas -B5

# Step 4: apply
kubectl kustomize staging | kubectl diff -f -
kubectl kustomize staging | kubectl apply -f -
kubectl kustomize prod | kubectl apply -f -

# Kustomize keeps no state -> remote ConfigMaps must be deleted manually
kubectl -n api-gateway-staging delete cm horizontal-scaling-config
kubectl -n api-gateway-prod delete cm horizontal-scaling-config
kubectl -n api-gateway-staging get hpa,cm
kubectl -n api-gateway-prod get hpa,cm
