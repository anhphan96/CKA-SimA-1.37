# CKA Simulator A trên iximiuz Labs

Thư mục này là nội dung tutorial cho iximiuz Labs (định dạng `labctl`):

```
tutorials/cka-simulator-a-k8s-1-37/index.md
```

- Playground: **k8s-omni** (kubeadm, `cplane-01` + `node-01` + `node-02`, CNI mặc định flannel).
- Khi playground khởi động, init task clone repo
  [anhphan96/CKA-SimA-1.37](https://github.com/anhphan96/CKA-SimA-1.37) lên `cplane-01`, cài lệnh `cka`,
  rồi chạy nền `cka setup-all` để dựng cả 20 câu.
- Mỗi câu có một task tự chấm: học viên chạy `cka check N`, câu đạt sẽ được đánh dấu ✅ trong bài.
- Mỗi lần khởi động, `cplane-01` tự sinh SSH key mới cho `root` và phát public key cho `node-01`, `node-02`
  (init task `init_cplane_sshkey`, `init_node*_ssh`), nên `root` trên `cplane-01` ssh được sang hai worker.

## Publish (cần tài khoản Premium hoặc Tinkerer)

Cài `labctl` và đăng nhập (một lần trên máy):

```bash
curl -sf https://labs.iximiuz.com/cli/install.sh | sh
labctl auth login
```

Lấy file tutorial từ repo rồi push (chạy được ngay trên `dev-machine` của một playground iximiuz):

```bash
git clone https://github.com/anhphan96/CKA-SimA-1.37.git ~/CKA-SimA-1.37

# chỉ lần đầu: tạo tutorial trên server (chỉ mình bạn thấy); ghi lại tên có hậu tố mà lệnh in ra
labctl content create tutorial cka-simulator-a-k8s-1-37 --dir ~/tutorials/cka-simulator-a-k8s-1-37

NAME=cka-simulator-a-k8s-1-37-1c1e9fad      # tên mà lệnh create in ra
cp ~/CKA-SimA-1.37/iximiuz/tutorials/cka-simulator-a-k8s-1-37/index.md ~/tutorials/cka-simulator-a-k8s-1-37/index.md
labctl content push tutorial $NAME --dir ~/tutorials/cka-simulator-a-k8s-1-37 --force
```

Sau khi push, mở tutorial trên labs.iximiuz.com và bấm **Start** để chạy thử.
Muốn chia sẻ hoặc công khai thì chỉnh quyền truy cập trong trang quản lý nội dung của iximiuz.

## Kiểm tra khi chạy thử

Trên `cplane-01`:

```bash
cka status                              # tiến độ dựng 20 câu, setup_rc của từng câu
tail -f /root/.cka-sima/setup-all.log   # log chi tiết
systemctl status cka-setup-all          # job chạy nền
```

Nếu một câu dựng lỗi (`setup_rc` khác 0), chạy lại riêng câu đó: `cka setup N`.
