#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
kubectl create ns project-t230 --dry-run=client -o yaml | kubectl apply -f -

# In the simulator there is no default StorageClass. Killercoda may have one
# (e.g. local-path) which would make a PVC without storageClassName use it.
# -> remove the default flag temporarily (restored by cleanup.bash)
: > "$STATE_DIR/q6-default-sc"
for SC in $(kubectl get sc -o json | python3 -c 'import sys,json; print(" ".join(i["metadata"]["name"] for i in json.load(sys.stdin)["items"] if (i["metadata"].get("annotations") or {}).get("storageclass.kubernetes.io/is-default-class")=="true"))'); do
  echo "$SC" >> "$STATE_DIR/q6-default-sc"
  kubectl patch sc "$SC" -p '{"metadata":{"annotations":{"storageclass.kubernetes.io/is-default-class":"false"}}}'
  echo "Default flag removed from StorageClass $SC (restored by cleanup)"
done

# hostPath directory on all nodes
mkdir -p /Volumes/Data
for N in $(kubectl get nodes -o jsonpath='{.items[*].metadata.name}'); do
  [[ "$N" == "$(hostname)" ]] && continue
  ssh -o StrictHostKeyChecking=no -o ConnectTimeout=5 "$N" mkdir -p /Volumes/Data 2>/dev/null || true
done

echo "[OK] Question 6 lab setup complete."
