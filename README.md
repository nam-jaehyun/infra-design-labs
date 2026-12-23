# infra-design-labs

『IT 인프라 설계』의 "따라 해 보기" 실습 파일 저장소입니다. 전체 설정 파일과 실행 순서는 장별 폴더에 있습니다. 교재의 설명과 함께 실습합니다.

가상의 대형 공연 티켓 예매 서비스(tickets.example.com)가 서버 한 대에서 시작해 이중화, Load Balancing, Cache, 보안, 코드형 인프라, Kubernetes로 커 가는 과정을 장마다 직접 만들어 봅니다.

작업할 컴퓨터의 홈 디렉터리에서 받아 `~/infra-design-labs`에 둡니다.

```bash
cd ~
git clone https://github.com/nam-jaehyun/infra-design-labs
```

## 장별 폴더

| 폴더 | 책의 절 | 내용 | 환경 |
|---|---|---|---|
| [common/netplan](common/netplan/) | 6.6절 | 실습 VM의 내부 네트워크 주소 설정 | Local VM |
| [ch06-keepalived](ch06-keepalived/) | 6.6, 6.7절 | Keepalived로 VIP 이중화, Failover 실험 | Local VM |
| [ch07-loadbalancing](ch07-loadbalancing/) | 7.6절 | IPVS와 HAProxy로 두 대에 나눠 받기 | Local VM |
| [ch08-nginx](ch08-nginx/) | 8.7, 8.8절 | Nginx 경로 나누기, TLS 종료, stream 중계 | Local VM |
| [ch09-cache](ch09-cache/) | 9.8, 9.9절 | Nginx HTTP Cache, Redis 앱 Cache | Local VM |
| [ch11-prometheus](ch11-prometheus/) | 11.7절 | Prometheus 지표 수집과 알림 규칙 | Local VM |
| [ch12-security](ch12-security/) | 12.7절 | ufw, SSH 설정 강화, sudo 최소 권한 | Local VM |
| [ch14-terraform](ch14-terraform/) | 14.4~14.7절 | Terraform으로 VPC, Subnet, EC2 만들기 | AWS |
| [ch15-ansible](ch15-ansible/) | 15.6, 15.7절 | Inventory, Playbook, Role로 3-Tier 배포 | AWS |
| [ch16-kubernetes](ch16-kubernetes/) | 16.7절 | k3s로 예매 웹 띄우고 되살리기 | Local VM |

폴더 안의 경로는 서버의 실제 경로를 따릅니다. 예를 들어 `ch06-keepalived/web-1/etc/keepalived/keepalived.conf`는 web-1의 `/etc/keepalived/keepalived.conf`에 둡니다. 배포판이 설치하는 설정 파일(nginx.conf, haproxy.cfg, redis.conf 등)은 통째로 싣지 않고, 더하거나 바꾸는 줄만 `.append`, `.changes`, `.http-snippet` 같은 파일로 둡니다. 넣을 위치는 각 폴더의 README에 있습니다.

## 실습 환경

- 운영체제는 모든 서버가 Ubuntu 24.04 LTS입니다.
- ch06~ch09, ch11, ch12, ch16 폴더는 자기 컴퓨터의 Local VM에서 합니다. Hypervisor는 VirtualBox, VMware, UTM, Hyper-V 가운데 어느 것이든 됩니다. VM마다 NAT Adapter(Package 내려받기)와 내부 네트워크 Adapter(10.0.1.0/24, 고정 주소)를 하나씩 붙입니다. VIP를 옮기는 실습은 Public Cloud에서는 별도 서비스 없이 동작하지 않기 때문입니다.
- ch14-terraform과 ch15-ansible은 AWS(서울 Region ap-northeast-2)에서 합니다.
- ch06~ch09, ch11, ch12 폴더의 실행 순서와 출력은 2026년 11월 3일 Ubuntu 24.04.3(Kernel 6.8.0-71)에서 실제로 확인했습니다. 그때의 주요 Package 버전은 apache2 2.4.58, keepalived 2.2.8, ipvsadm 1.31, haproxy 2.8.30, wrk 4.1.0, nginx 1.24.0, python3-flask 3.0.2, python3-redis 4.3.4, redis-server 7.0.15, prometheus 2.45.3, prometheus-node-exporter 1.7.0, ufw 0.36.2, openssh-server 9.6p1, curl 8.5.0입니다.

| Host | 주소 | 역할 |
|---|---|---|
| lb-1 | 10.0.1.10 | Load Balancer, Reverse Proxy |
| web-1 | 10.0.1.11 | 웹·앱 서버 1 |
| web-2 | 10.0.1.12 | 웹·앱 서버 2 |
| cache-1 | 10.0.1.21 | Cache (Nginx HTTP Cache, Redis) |
| db-1 | 10.0.2.11 | 데이터베이스 (ch15-ansible) |
| VIP | 10.0.1.100 | Keepalived가 넘겨받는 가상 주소 |
| client | 10.0.1.50 | 요청을 보내는 PC |
| ansible-1 | 10.0.1.5 | Ansible Control Node (ch15-ansible, AWS) |
| k8s-1 ~ k8s-3 | 10.0.1.31 ~ 10.0.1.33 | k3s 서버와 Agent (ch16-kubernetes) |

## 주의

- **AWS 비용:** ch14-terraform과 ch15-ansible은 실제 요금이 나갑니다. 실습이 끝나면 바로 `terraform destroy`로 지우고, AWS Console에서 남은 Resource가 없는지 확인합니다.
- **비밀 값:** Private Key(`*.pem`), `terraform.tfstate`, `terraform.tfvars`, Ansible Vault 파일(`vault.yml`), kubeconfig는 저장소에 올리지 않습니다. `.gitignore`가 막아 두었고, 예시는 `*.example` 파일로만 둡니다. 예시 파일의 비밀번호 자리(`<password>` 등)는 자기 값으로 바꿉니다.
- **실습망 밖에 열지 않기:** 실습용 설정에는 인증 없이 열리는 포트(Prometheus 9090, node_exporter 9100 등)가 있습니다. 실습 VM은 외부에서 접속할 수 없는 내부 네트워크에 둡니다.
- Package 버전에 따라 출력 모양이 책과 조금 다를 수 있습니다.

## License

[MIT License](LICENSE)
