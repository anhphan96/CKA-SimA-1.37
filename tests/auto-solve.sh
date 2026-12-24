#!/bin/bash
# Automated reference solutions (non-interactive) used to self-test the labs
Q=$1
case $Q in
1) KC=/course/1/kubeconfig
   kubectl --kubeconfig $KC config get-contexts -o name > /course/1/contexts
   kubectl --kubeconfig $KC config current-context > /course/1/current-context
   kubectl --kubeconfig $KC config view --raw -o jsonpath='{.users[?(@.name=="account-0027@internal")].user.client-certificate-data}' | base64 -d > /course/1/cert ;;
2) kubectl create ns cert-manager
   helm -n cert-manager install cert-manager jetstack/cert-manager --set crds.enabled=true --wait --timeout 6m
   cat > /course/2/cluster-issuer.yaml <<'EOF'
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: course-issuer
spec:
  selfSigned:
    crlDistributionPoints:
    - http://example.com/crl
EOF
   for i in 1 2 3 4 5 6; do kubectl apply -f /course/2/cluster-issuer.yaml && break; sleep 10; done ;;
3) kubectl -n project-h800 scale sts o3db --replicas 1; sleep 15 ;;
4) kubectl -n project-c13 get pod -o jsonpath="{range .items[*]}{.metadata.name} {.status.qosClass}{'\n'}" | awk '$2=="BestEffort"{print $1}' > /course/4/pods-terminated-first.txt ;;
5) cd /course/5/api-gateway
   python3 - <<'EOF'
for f in ['base/api-gateway.yaml','staging/api-gateway.yaml','prod/api-gateway.yaml']:
    docs=open(f).read().split('\n---\n')
    docs=[d for d in docs if 'kind: ConfigMap' not in d]
    open(f,'w').write('\n---\n'.join(docs).strip()+'\n')
EOF
   cat >> base/api-gateway.yaml <<'EOF'
---
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: api-gateway
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: api-gateway
  minReplicas: 2
  maxReplicas: 4
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 50
EOF
   cat >> prod/api-gateway.yaml <<'EOF'
---
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: api-gateway
spec:
  maxReplicas: 6
EOF
   kubectl kustomize staging | kubectl apply -f -
   kubectl kustomize prod | kubectl apply -f -
   kubectl -n api-gateway-staging delete cm horizontal-scaling-config
   kubectl -n api-gateway-prod delete cm horizontal-scaling-config ;;
6) kubectl apply -f - <<'EOF'
kind: PersistentVolume
apiVersion: v1
metadata:
  name: safari-pv
spec:
  capacity:
    storage: 2Gi
  accessModes: [ReadWriteOnce]
  hostPath:
    path: /Volumes/Data
---
kind: PersistentVolumeClaim
apiVersion: v1
metadata:
  name: safari-pvc
  namespace: project-t230
spec:
  accessModes: [ReadWriteOnce]
  resources:
    requests:
      storage: 2Gi
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: safari
  namespace: project-t230
spec:
  selector:
    matchLabels: {app: safari}
  template:
    metadata:
      labels: {app: safari}
    spec:
      volumes:
      - name: data
        persistentVolumeClaim:
          claimName: safari-pvc
      containers:
      - name: httpd
        image: httpd:2-alpine
        volumeMounts:
        - name: data
          mountPath: /tmp/safari-data
EOF
   kubectl -n project-t230 rollout status deploy safari --timeout=120s ;;
7) echo 'kubectl top node' > /course/7/node.sh
   echo 'kubectl top pod --containers=true' > /course/7/pod.sh ;;
8) V=$(kubectl get node controlplane -o jsonpath='{.status.nodeInfo.kubeletVersion}'); V=${V#v}
   ssh -o StrictHostKeyChecking=no node01 "apt-get update -qq; P=\$(apt-cache madison kubelet | awk '{print \$3}' | grep '^$V-' | head -1); echo pkg=\$P; apt-mark unhold kubelet kubectl; DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --allow-change-held-packages kubelet=\$P kubectl=\$P; apt-mark hold kubelet kubectl; systemctl daemon-reload; systemctl restart kubelet"
   J=$(kubeadm token create --print-join-command)
   ssh -o StrictHostKeyChecking=no node01 "$J"
   sleep 30 ;;
9) kubectl apply -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: api-contact
  namespace: project-swan
spec:
  serviceAccountName: secret-reader
  containers:
  - name: api-contact
    image: nginx:1-alpine
EOF
   kubectl -n project-swan wait pod api-contact --for=condition=Ready --timeout=120s
   kubectl -n project-swan exec api-contact -- sh -c 'curl -s --cacert /var/run/secrets/kubernetes.io/serviceaccount/ca.crt https://kubernetes.default/api/v1/secrets -H "Authorization: Bearer $(cat /var/run/secrets/kubernetes.io/serviceaccount/token)"' > /course/9/result.json ;;
10) kubectl -n project-hamster create sa processor
    kubectl -n project-hamster create role processor --verb=create --resource=secret --resource=configmap
    kubectl -n project-hamster create rolebinding processor --role processor --serviceaccount project-hamster:processor ;;
11) kubectl apply -f - <<'EOF'
apiVersion: apps/v1
kind: DaemonSet
metadata:
  labels: {id: ds-important, uuid: 18426a0b-5f59-4e10-923f-c0e078e82462}
  name: ds-important
  namespace: project-tiger
spec:
  selector:
    matchLabels: {id: ds-important, uuid: 18426a0b-5f59-4e10-923f-c0e078e82462}
  template:
    metadata:
      labels: {id: ds-important, uuid: 18426a0b-5f59-4e10-923f-c0e078e82462}
    spec:
      containers:
      - image: httpd:2-alpine
        name: ds-important
        resources:
          requests: {cpu: 10m, memory: 10Mi}
      tolerations:
      - effect: NoSchedule
        key: node-role.kubernetes.io/control-plane
EOF
    ;;
12) kubectl apply -f - <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  labels: {id: very-important}
  name: deploy-important
  namespace: project-tiger
spec:
  replicas: 3
  selector:
    matchLabels: {id: very-important}
  template:
    metadata:
      labels: {id: very-important}
    spec:
      containers:
      - {image: nginx:1-alpine, name: container1}
      - {image: registry.k8s.io/pause:3.10, name: container2}
      affinity:
        podAntiAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
          - labelSelector:
              matchExpressions:
              - {key: id, operator: In, values: [very-important]}
            topologyKey: kubernetes.io/hostname
EOF
    ;;
13) kubectl apply -f - <<'EOF'
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: traffic-director
  namespace: project-r500
spec:
  parentRefs:
    - name: main
  hostnames: ["r500.gateway"]
  rules:
    - matches: [{path: {type: PathPrefix, value: /desktop}}]
      backendRefs: [{name: web-desktop, port: 80}]
    - matches: [{path: {type: PathPrefix, value: /mobile}}]
      backendRefs: [{name: web-mobile, port: 80}]
    - matches:
        - path: {type: PathPrefix, value: /auto}
          headers: [{type: Exact, name: user-agent, value: mobile}]
      backendRefs: [{name: web-mobile, port: 80}]
    - matches: [{path: {type: PathPrefix, value: /auto}}]
      backendRefs: [{name: web-desktop, port: 80}]
EOF
    sleep 10 ;;
14) openssl x509 -noout -enddate -in /etc/kubernetes/pki/apiserver.crt | cut -d= -f2 > /course/14/expiration
    echo "kubeadm certs renew apiserver" > /course/14/kubeadm-renew-certs.sh ;;
15) kubectl apply -f - <<'EOF'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: np-backend
  namespace: project-snake
spec:
  podSelector:
    matchLabels: {app: backend}
  policyTypes: [Egress]
  egress:
    - to: [{podSelector: {matchLabels: {app: db1}}}]
      ports: [{protocol: TCP, port: 1111}]
    - to: [{podSelector: {matchLabels: {app: db2}}}]
      ports: [{protocol: TCP, port: 2222}]
EOF
    sleep 5 ;;
16) kubectl -n kube-system get cm coredns -o yaml > /course/16/coredns_backup.yaml
    kubectl -n kube-system get cm coredns -o yaml | sed 's/kubernetes cluster.local/kubernetes custom-domain cluster.local/' | kubectl apply -f -
    kubectl -n kube-system rollout restart deploy coredns
    kubectl -n kube-system rollout status deploy coredns --timeout=120s ;;
17) kubectl -n project-tiger run tigers-reunite --image=httpd:2-alpine --labels "pod=container,container=pod"
    kubectl -n project-tiger wait pod tigers-reunite --for=condition=Ready --timeout=120s
    N=$(kubectl -n project-tiger get pod tigers-reunite -o jsonpath='{.spec.nodeName}')
    CID=$(ssh -o StrictHostKeyChecking=no $N "crictl ps --name tigers-reunite -q" | head -1 | cut -c1-13)
    RT=$(ssh -o StrictHostKeyChecking=no $N "crictl inspect $CID" | grep -o '"runtimeType": *"[^"]*"' | head -1 | cut -d'"' -f4)
    echo "$CID $RT" > /course/17/pod-container.txt
    ssh -o StrictHostKeyChecking=no $N "crictl logs $CID" &> /course/17/pod-container.log ;;
18) cat > /course/p1/etcd-info.txt <<EOF
Server private key location: /etc/kubernetes/pki/etcd/server.key
Server certificate expiration date: $(openssl x509 -noout -enddate -in /etc/kubernetes/pki/etcd/server.crt | cut -d= -f2)
Is client certificate authentication enabled: yes
EOF
    ;;
19) kubectl -n project-hamster run p2-pod --image=nginx:1-alpine
    kubectl -n project-hamster wait pod p2-pod --for=condition=Ready --timeout=120s
    kubectl -n project-hamster expose pod p2-pod --name p2-service --port 3000 --target-port 80
    sleep 10
    if kubectl -n kube-system get ds kube-proxy >/dev/null 2>&1; then
      iptables-save | grep p2-service > /course/p2/iptables.txt
    else
      SVC_IP=$(kubectl -n project-hamster get svc p2-service -o jsonpath='{.spec.clusterIP}')
      kubectl -n kube-system exec ds/cilium -c cilium-agent -- cilium-dbg service list | grep -A3 "$SVC_IP:3000" > /course/p2/iptables.txt
    fi
    kubectl -n project-hamster delete svc p2-service
    sleep 10 ;;
20) kubectl run check-ip --image=httpd:2-alpine
    kubectl expose pod check-ip --name check-ip-service --port 80
    sed -i 's#--service-cluster-ip-range=.*#--service-cluster-ip-range=11.96.0.0/12#' /etc/kubernetes/manifests/kube-apiserver.yaml
    sleep 15; timeout 240 bash -c 'until kubectl get --raw=/readyz >/dev/null 2>&1; do sleep 5; done'
    sed -i 's#--service-cluster-ip-range=.*#--service-cluster-ip-range=11.96.0.0/12#' /etc/kubernetes/manifests/kube-controller-manager.yaml
    sleep 20; timeout 240 bash -c 'until kubectl get --raw=/readyz >/dev/null 2>&1; do sleep 5; done'
    kubectl apply -f - <<'EOF'
apiVersion: networking.k8s.io/v1
kind: ServiceCIDR
metadata:
  name: svc-cidr-new
spec:
  cidrs:
  - 11.96.0.0/12
EOF
    kubectl delete servicecidr kubernetes --wait=false
    sleep 5
    kubectl expose pod check-ip --name check-ip-service2 --port 80 ;;
esac
