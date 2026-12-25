# CKA Simulator A (Kubernetes 1.37) – Practice Labs

Bộ lab tự luyện dựng lại **17 câu + 3 Preview** của *Killer.sh CKA Simulator A – Kubernetes 1.37*,
theo đúng cấu trúc của repo [CKA-PREP-2025-v2](https://github.com/markdjones82/CKA-PREP-2025-v2).
Chạy trên **Killercoda CKA playground** (controlplane + node01) hoặc cluster kubeadm của bạn.

Mỗi câu nằm trong một thư mục riêng:

| File | Mục đích |
|---|---|
| `LabSetUp.bash` | Dựng môi trường cho câu hỏi |
| `Questions.bash` | Đề bài (giữ nguyên nội dung Simulator, có ghi chú khi phải điều chỉnh cho Killercoda) |
| `SolutionNotes.bash` | Lời giải từng bước |
| `validate.bash` | Tự chấm, in `PASS`/`FAIL` cho từng tiêu chí |
| `cleanup.bash` | Dọn tài nguyên, khôi phục cấu hình đã đổi |

> Chạy tất cả script bằng **root trên controlplane** (Killercoda mặc định là root).

---

## Danh sách câu hỏi

| # | Thư mục | Chủ đề | Ghi chú |
|---|---|---|---|
| 1 | Question-1-Contexts | kubeconfig contexts, decode cert | |
| 2 | Question-2-CRD-Helm-Cert-Manager | Helm + cert-manager + ClusterIssuer | cần Internet (charts.jetstack.io) |
| 3 | Question-3-Scale-Down-StatefulSet | Scale StatefulSet | |
| 4 | Question-4-Pods-Terminated-First | QoS class / eviction | |
| 5 | Question-5-Kustomize-HPA | Kustomize base/overlay + HPA | cài metrics-server |
| 6 | Question-6-Storage-PV-PVC | PV / PVC / Deployment volume | tạm bỏ default StorageClass, cleanup sẽ trả lại |
| 7 | Question-7-Node-Pod-Resource-Usage | `kubectl top` | cài metrics-server |
| 8 | Question-8-Upgrade-Join-Node | Upgrade kubelet + `kubeadm join` | ⚠️ setup **gỡ node01 khỏi cluster** và hạ version |
| 9 | Question-9-Contact-API-From-Pod | curl K8s API bằng SA token | |
| 10 | Question-10-RBAC-SA-Role-RoleBinding | RBAC | |
| 11 | Question-11-DaemonSet-All-Nodes | DaemonSet + toleration | |
| 12 | Question-12-Deployment-All-Nodes | podAntiAffinity / topologySpread | Killercoda có 1 worker → kết quả 1/3 Ready |
| 13 | Question-13-Gateway-API-HTTPRoute | Gateway API, HTTPRoute, header match | cài Gateway API CRDs + NGINX Gateway Fabric (NodePort 30080) |
| 14 | Question-14-Certificate-Validity | openssl / kubeadm certs | |
| 15 | Question-15-NetworkPolicy | NetworkPolicy egress | CNI phải hỗ trợ NetworkPolicy |
| 16 | Question-16-CoreDNS-Config | CoreDNS custom-domain + backup | cleanup khôi phục Corefile gốc |
| 17 | Question-17-Crictl-Container-Info | crictl inspect / logs | |
| 18 | Question-18-Preview-ETCD-Information | etcd cert / key / client-cert-auth | Preview 1, file `/course/p1/...` |
| 19 | Question-19-Preview-Kube-Proxy-Iptables | kube-proxy iptables | Preview 2. Killercoda không có kube-proxy (Cilium) → làm bằng `cilium-dbg service list` |
| 20 | Question-20-Preview-Service-CIDR | Đổi Service CIDR, ServiceCIDR | ⚠️ sửa control plane, nên làm **cuối cùng** |

Tên host trong Simulator (`cka9412`, `cka3962-node1`, …) được đổi thành `controlplane` / `node01` của Killercoda.
Đường dẫn `/course/N/...` giữ nguyên như Simulator.

---

## Cách dùng

### 1. Đưa repo lên Killercoda

Mở [Killercoda CKA playground](https://killercoda.com/playgrounds/scenario/cka), trong terminal chạy:

```bash
git clone https://github.com/anhphan96/CKA-SimA-1.37.git ~/CKA-SimA-1.37
cd ~/CKA-SimA-1.37
chmod +x scripts/*.sh */*.bash tests/*.sh
```

> Mọi lệnh ở các bước sau đều chạy trong thư mục `~/CKA-SimA-1.37`.

Hoặc dùng lệnh một dòng: tự clone vào `~/CKA-SimA-1.37` (nếu chưa có) rồi dựng luôn câu 5:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/anhphan96/CKA-SimA-1.37/main/scripts/setup_question.sh) 5
cd ~/CKA-SimA-1.37
```

### 2. Làm bài

```bash
scripts/run-question.sh 5          # dựng lab + in đề
cat Question-5-*/SolutionNotes.bash   # xem gợi ý khi cần
scripts/validate-question.sh 5     # chấm điểm
scripts/cleanup-question.sh 5      # dọn dẹp
```

Chấm hoặc dọn tất cả:

```bash
scripts/validate-question.sh all
scripts/cleanup-question.sh all
```

`validate.bash` trả về exit code `0` khi mọi tiêu chí đều PASS.

---

## Lưu ý

- **Q8** gỡ `node01` khỏi cluster (drain, delete, `kubeadm reset`) rồi hạ kubelet/kubectl xuống minor trước đó.
  Các câu cần node01 (Q11, Q12, Q17) chỉ làm được sau khi bạn join lại node01 (chính là đáp án của Q8).
- **Q20** đổi `--service-cluster-ip-range` của kube-apiserver và kube-controller-manager. `cleanup.bash` trả lại manifest gốc
  và gỡ ServiceCIDR `kubernetes` đang kẹt Terminating (nếu không, mọi Service mới sẽ lỗi "range is full"). Nên làm câu này cuối cùng.
- **Killercoda dùng Cilium với kube-proxy replacement** (không có kube-proxy, không có rule `KUBE-SVC`).
  Q19 tự nhận biết: có kube-proxy thì chấm theo iptables, không có thì chấm theo bảng service của Cilium.
- **Q15**: nếu CNI không enforce NetworkPolicy (ví dụ chỉ có flannel), tiêu chí "vault bị chặn" sẽ FAIL dù policy đúng.
  Các tiêu chí kiểm tra cấu trúc policy vẫn chấm được.
- **Q13** tải manifest từ GitHub (Gateway API v1.2.1, NGINX Gateway Fabric v1.6.2) và image từ Docker Hub / ghcr.io.
- **Q12** và **Q11** phụ thuộc số node. Validate so với số node thực tế, không cố định số 2 hay 3.
- Trạng thái nội bộ (backup Corefile, manifest gốc, StorageClass mặc định, …) được lưu ở `/root/.cka-sima/`.
- Đề bài, lời giải và tiêu chí chấm được dựng lại từ đề Simulator A. Đây là tài liệu luyện tập, không phải đề thi thật.

## Làm như một bài thi (lệnh `cka`)

`scripts/cka` cho phép làm lần lượt từng câu: mỗi lần chuyển câu, câu cũ được dọn sạch rồi câu mới mới được dựng
(tutorial trên iximiuz Labs dùng lệnh này).

```bash
ln -sf "$PWD/scripts/cka" /usr/local/bin/cka
cka goto 1         # dựng câu 1
cka check 1        # chấm câu 1
cka next           # dọn câu hiện tại, dựng câu tiếp theo
cka goto 5         # nhảy tới câu bất kỳ (dọn câu hiện tại trước)
cka status         # câu đang dựng + các câu đã PASS
cka solution 5     # xem lời giải
```

Trên iximiuz Labs (playground `k8s-omni`: `cplane-01`, `node-01`, `node-02`), Q8 dùng `node-02` làm worker cần join lại.
`cleanup.bash` của Q8 tự đưa worker về đúng phiên bản và join lại cluster nếu câu này bị bỏ qua.
Tutorial nằm trong thư mục [`iximiuz/`](iximiuz/).

## Self-test (kiểm tra cả bộ đề)

`tests/run-selftest.sh` chạy cho từng câu: setup → lời giải mẫu (`tests/auto-solve.sh`) → validate, rồi ghi kết quả vào `/root/report.txt`.

```bash
tests/run-selftest.sh "1 2 3 4 5 6 7 9 10 11 12 13 14 15 16 17 18 19 8 20"
cat /root/report.txt
```

Kết quả đã test trên Killercoda CKA playground (v1.37.1, Cilium, 24/12/2026): **20/20 câu PASS**.

## Thứ tự gợi ý

1 → 7, 9 → 17, 18, 19, rồi **8**, cuối cùng **20**.
