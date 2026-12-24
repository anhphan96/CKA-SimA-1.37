kubectl run api-contact --image=nginx:1-alpine --dry-run=client -o yaml > 9.yaml
# add:  metadata.namespace: project-swan
#       spec.serviceAccountName: secret-reader
vim 9.yaml
kubectl apply -f 9.yaml

kubectl -n project-swan exec api-contact -it -- sh
  curl -k https://kubernetes.default                 # 403 system:anonymous
  TOKEN=$(cat /var/run/secrets/kubernetes.io/serviceaccount/token)
  curl -k https://kubernetes.default/api/v1/secrets -H "Authorization: Bearer ${TOKEN}"
  # without -k:
  CACERT=/var/run/secrets/kubernetes.io/serviceaccount/ca.crt
  curl --cacert ${CACERT} https://kubernetes.default/api/v1/secrets -H "Authorization: Bearer ${TOKEN}" > result.json
  exit

kubectl -n project-swan exec api-contact -- cat result.json > /course/9/result.json
kubectl auth can-i list secret --as system:serviceaccount:project-swan:secret-reader
