kubectl -n project-hamster create sa processor
kubectl -n project-hamster create role processor --verb=create --resource=secret --resource=configmap
kubectl -n project-hamster create rolebinding processor --role processor --serviceaccount project-hamster:processor

SA=system:serviceaccount:project-hamster:processor
kubectl -n project-hamster auth can-i create secret    --as $SA   # yes
kubectl -n project-hamster auth can-i create configmap --as $SA   # yes
kubectl -n project-hamster auth can-i create pod       --as $SA   # no
kubectl -n project-hamster auth can-i delete secret    --as $SA   # no
kubectl -n project-hamster auth can-i get configmap    --as $SA   # no
