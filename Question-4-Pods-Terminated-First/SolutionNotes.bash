# Manual: look for Pods without resource requests
kubectl -n project-c13 describe pod | grep -A 3 -E 'Requests|^Name:'

# jsonpath: resources per Pod
kubectl -n project-c13 get pod -o jsonpath="{range .items[*]} {.metadata.name}{.spec.containers[*].resources}{'\n'}"

# or QoS class -> BestEffort Pods are evicted first
kubectl -n project-c13 get pod -o jsonpath="{range .items[*]}{.metadata.name} {.status.qosClass}{'\n'}"

kubectl -n project-c13 get pod -o jsonpath="{range .items[*]}{.metadata.name} {.status.qosClass}{'\n'}" \
  | awk '$2=="BestEffort"{print $1}' > /course/4/pods-terminated-first.txt
cat /course/4/pods-terminated-first.txt
