# Question 6 | Storage, PV, PVC, Pod volume
#
# Task
# 1. Create a new PersistentVolume named safari-pv. It should have a capacity of
#    2Gi, accessMode ReadWriteOnce, hostPath /Volumes/Data and no
#    storageClassName defined.
# 2. Next create a new PersistentVolumeClaim in Namespace project-t230 named
#    safari-pvc. It should request 2Gi storage, accessMode ReadWriteOnce and should
#    not define a storageClassName. The PVC should be bound to the PV correctly.
# 3. Finally create a new Deployment safari in Namespace project-t230 which mounts
#    that volume at /tmp/safari-data. The Pods of that Deployment should be of
#    image httpd:2-alpine.
#
# Documentation Reference
# https://kubernetes.io/docs/concepts/storage/persistent-volumes/
# https://kubernetes.io/docs/tasks/configure-pod-container/configure-persistent-volume-storage/
