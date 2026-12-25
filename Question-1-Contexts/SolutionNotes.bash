# 1. All context names
kubectl --kubeconfig /course/1/kubeconfig config get-contexts
kubectl --kubeconfig /course/1/kubeconfig config get-contexts -o name > /course/1/contexts

# 2. Current context
kubectl --kubeconfig /course/1/kubeconfig config current-context > /course/1/current-context

# 3. Client certificate of account-0027 (base64-decoded)
kubectl --kubeconfig /course/1/kubeconfig config view --raw \
  -o jsonpath='{.users[?(@.name=="account-0027@internal")].user.client-certificate-data}' \
  | base64 -d > /course/1/cert

cat /course/1/contexts /course/1/current-context
openssl x509 -in /course/1/cert -noout -subject
