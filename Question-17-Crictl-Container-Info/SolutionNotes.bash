kubectl -n project-tiger run tigers-reunite --image=httpd:2-alpine --labels "pod=container,container=pod"
kubectl -n project-tiger get pod tigers-reunite -o wide       # -> NODE, e.g. node01

ssh node01
crictl ps | grep tigers-reunite                                # container ID, e.g. ba62e5d465ff0
crictl inspect ba62e5d465ff0 | grep runtimeType               # "io.containerd.runc.v2"
crictl logs ba62e5d465ff0
exit

# on the controlplane:
echo "ba62e5d465ff0 io.containerd.runc.v2" > /course/17/pod-container.txt
ssh node01 'crictl logs ba62e5d465ff0' &> /course/17/pod-container.log
cat /course/17/pod-container.txt /course/17/pod-container.log
