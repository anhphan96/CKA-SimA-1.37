kubectl -n project-snake get pod -L app -o wide
DB1=$(kubectl -n project-snake get pod db1-0 -o jsonpath='{.status.podIP}')
DB2=$(kubectl -n project-snake get pod db2-0 -o jsonpath='{.status.podIP}')
VAULT=$(kubectl -n project-snake get pod vault-0 -o jsonpath='{.status.podIP}')
kubectl -n project-snake exec backend-0 -- curl -s "$DB1":1111     # database one
kubectl -n project-snake exec backend-0 -- curl -s "$VAULT":3333   # vault secret storage

cat > 15_np.yaml <<'EOF'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: np-backend
  namespace: project-snake
spec:
  podSelector:
    matchLabels:
      app: backend
  policyTypes:
    - Egress
  egress:
    - to:                       # rule 1: db1 AND 1111
      - podSelector:
          matchLabels:
            app: db1
      ports:
      - protocol: TCP
        port: 1111
    - to:                       # rule 2: db2 AND 2222
      - podSelector:
          matchLabels:
            app: db2
      ports:
      - protocol: TCP
        port: 2222
EOF
# WRONG: one rule with both podSelectors and both ports -> (db1 OR db2) AND (1111 OR 2222)
kubectl create -f 15_np.yaml
kubectl -n project-snake describe networkpolicy np-backend

kubectl -n project-snake exec backend-0 -- curl -s -m 3 "$DB1":1111    # works
kubectl -n project-snake exec backend-0 -- curl -s -m 3 "$DB2":2222    # works
kubectl -n project-snake exec backend-0 -- curl -s -m 3 "$VAULT":3333  # timeout
