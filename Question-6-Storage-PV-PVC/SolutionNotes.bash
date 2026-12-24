cat > 6_pv.yaml <<'EOF'
kind: PersistentVolume
apiVersion: v1
metadata:
  name: safari-pv
spec:
  capacity:
    storage: 2Gi
  accessModes:
  - ReadWriteOnce
  hostPath:
    path: "/Volumes/Data"
EOF
kubectl create -f 6_pv.yaml

cat > 6_pvc.yaml <<'EOF'
kind: PersistentVolumeClaim
apiVersion: v1
metadata:
  name: safari-pvc
  namespace: project-t230
spec:
  accessModes:
  - ReadWriteOnce
  resources:
    requests:
      storage: 2Gi
EOF
kubectl create -f 6_pvc.yaml
kubectl -n project-t230 get pv,pvc      # both Bound

kubectl -n project-t230 create deploy safari --image=httpd:2-alpine --dry-run=client -o yaml > 6_dep.yaml
# add to the Pod spec:
#   volumes:
#   - name: data
#     persistentVolumeClaim:
#       claimName: safari-pvc
# add to the container:
#   volumeMounts:
#   - name: data
#     mountPath: /tmp/safari-data
vim 6_dep.yaml
kubectl create -f 6_dep.yaml
kubectl -n project-t230 describe pod -l app=safari | grep -A2 Mounts:
