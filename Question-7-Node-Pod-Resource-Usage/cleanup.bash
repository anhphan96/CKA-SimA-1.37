#!/bin/bash
# Cleanup script for Question 7 - Node and Pod Resource Usage
set -uo pipefail
echo "Cleaning up Question 7: Node and Pod Resource Usage..."

rm -rf /course/7
# metrics-server is left installed (harmless). To remove:
#   kubectl delete -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml

echo "[OK] Question 7 cleanup complete"
