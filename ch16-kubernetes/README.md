# 16장 k3s로 예매 웹 띄우고 되살리기

VM 세 대로 k3s Cluster를 만들고, 예매 웹을 Pod 3개로 띄운 뒤 Pod와 Node를 멈춰 보고 Rolling Update와 되돌리기를 해 본다. 책 16.7절 (16.2절의 Manifest도 같은 파일이다).

## 필요한 서버

Ubuntu 24.04 LTS VM 세 대. vCPU 2개, 메모리 2GB, 디스크 20GB를 권한다. 이 장에서만 쓰는 Host다.

| Host | 주소 | 역할 |
|---|---|---|
| k8s-1 | 10.0.1.31 | k3s 서버 (Control Plane 겸 Worker) |
| k8s-2 | 10.0.1.32 | k3s Agent (Worker) |
| k8s-3 | 10.0.1.33 | k3s Agent (Worker) |
| 클라이언트 | 10.0.1.50 | curl로 확인 |

내부 네트워크 인터페이스 이름은 `ip link`로 확인하고, 아래 명령의 `ens3`을 바꾼다. 세 대의 Host 이름은 서로 달라야 한다 (`sudo hostnamectl set-hostname k8s-1`). Node 사이에 TCP 6443, UDP 8472, TCP 10250이 통해야 한다. ufw가 켜져 있다면 끈다.

## 파일

| 저장소의 파일 | 놓을 위치 |
|---|---|
| `k8s-1/tickets-web.yaml` | k8s-1의 작업 폴더 (예: `~/tickets-web.yaml`) |

ConfigMap, Deployment, Service 세 객체를 `---`로 나눠 한 파일에 담았다.

## 실행 순서

1. k3s 서버 설치 (k8s-1)
   ```
   curl -sfL https://get.k3s.io | sh -s - server \
       --node-ip 10.0.1.31 --flannel-iface ens3 \
       --write-kubeconfig-mode 644
   sudo cat /var/lib/rancher/k3s/server/node-token
   ```
2. Agent 붙이기 (k8s-2, k8s-3). `<token>`에 1단계의 Token을 넣고 `--node-ip`는 Node마다 바꾼다 (k8s-3은 10.0.1.33).
   ```
   curl -sfL https://get.k3s.io | \
       K3S_URL=https://10.0.1.31:6443 K3S_TOKEN=<token> \
       sh -s - agent --node-ip 10.0.1.32 --flannel-iface ens3
   ```
   k8s-1에서 `kubectl get nodes -o wide`로 세 Node가 Ready이고 INTERNAL-IP가 10.0.1.31~33인지 본다.
3. 배포 (k8s-1)
   ```
   kubectl apply -f tickets-web.yaml
   kubectl get pods -o wide
   ```
4. 확인 (클라이언트): 어느 Node로 보내도 `tickets web <Pod 이름> nginx/1.28.x`가 온다.
   ```
   for ip in 10.0.1.31 10.0.1.32 10.0.1.33; do
       curl -s http://$ip:30080/; done
   ```
5. 장애 실험 1: `kubectl get pods -o wide -w`를 띄워 두고 `kubectl delete pod <Pod 이름>`.
6. 장애 실험 2: 클라이언트에서 아래 반복을 띄워 두고, Hypervisor에서 k8s-3의 전원을 끈다. 약 1분 뒤 NotReady, 약 6분 뒤 Pod가 다른 Node에 다시 생긴다. k8s-3의 전원을 켜서 되돌린다.
   ```
   while true; do curl -s -m 2 http://10.0.1.31:30080/ \
       || echo fail; sleep 1; done
   ```
7. 늘리기와 Rolling Update (k8s-1)
   ```
   kubectl scale deployment/tickets-web --replicas=5
   kubectl apply -f tickets-web.yaml          # 파일의 replicas: 3으로 되돌림
   kubectl set image deployment/tickets-web web=nginx:1.29
   kubectl rollout status deployment/tickets-web
   kubectl rollout history deployment/tickets-web
   kubectl rollout undo deployment/tickets-web
   kubectl set image deployment/tickets-web web=nginx:1.28-typo   # 실패하는 배포, Ctrl+C
   kubectl rollout undo deployment/tickets-web
   ```

## 정리

```
kubectl delete -f tickets-web.yaml          # 객체만 지울 때 (k8s-1)
/usr/local/bin/k3s-agent-uninstall.sh       # k8s-2, k8s-3 먼저
/usr/local/bin/k3s-uninstall.sh             # 마지막에 k8s-1
```

## 주의

- Node Token(`node-token`)과 kubeconfig(`/etc/rancher/k3s/k3s.yaml`)는 Cluster 관리 권한을 주는 비밀 값이다. 이 저장소나 다른 Git 저장소에 넣지 않는다.
- `--write-kubeconfig-mode 644`는 1인 실습용이다. 여러 사람이 쓰는 서버에서는 빼고 `sudo kubectl`을 쓴다.
- 설치 Script는 실행한 날의 안정 버전을 설치한다. 버전을 고정하려면 `INSTALL_K3S_VERSION`을 준다.
- 8472 포트는 인터넷에 열지 않는다.
