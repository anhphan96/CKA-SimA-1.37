kubectl -n project-h800 get pod | grep o3db
# find the owner
kubectl -n project-h800 get deploy,ds,sts | grep o3db
kubectl -n project-h800 get pod --show-labels | grep o3db

kubectl -n project-h800 scale sts o3db --replicas 1
kubectl -n project-h800 get sts o3db
