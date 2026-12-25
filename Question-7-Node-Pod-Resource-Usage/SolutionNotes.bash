kubectl top -h
kubectl top node
kubectl top pod -h        # --containers

# use full command names, not aliases
echo 'kubectl top node' > /course/7/node.sh
echo 'kubectl top pod --containers=true' > /course/7/pod.sh

bash /course/7/node.sh
bash /course/7/pod.sh
