# 실습 VM 고정 주소 (netplan)

6.6절 "실습 환경"의 netplan 예를 Host마다 만든 것이다. Local VM 실습의 VM이 모두 이 방식으로 내부 네트워크 주소를 받는다.

## 파일과 위치

| 파일 | 놓을 위치 | 주소 | 실습 폴더 |
|---|---|---|---|
| `web-1/etc/netplan/60-lab.yaml` | web-1의 `/etc/netplan/60-lab.yaml` | 10.0.1.11/24 | ch06-keepalived |
| `web-2/etc/netplan/60-lab.yaml` | web-2의 같은 위치 | 10.0.1.12/24 | ch06-keepalived |
| `lb-1/etc/netplan/60-lab.yaml` | lb-1의 같은 위치 | 10.0.1.10/24 | ch07-loadbalancing |
| `cache-1/etc/netplan/60-lab.yaml` | cache-1의 같은 위치 | 10.0.1.21/24 | ch09-cache |
| `client/etc/netplan/60-lab.yaml` | 클라이언트를 VM으로 둘 때만 | 10.0.1.50/24 | ch06-keepalived |
| `k8s-1` ~ `k8s-3/etc/netplan/60-lab.yaml` | k8s-1 ~ k8s-3의 같은 위치 | 10.0.1.31 ~ 33/24 | ch16-kubernetes |

## 적용 순서 (6.6절)

VM마다 NAT Adapter(DHCP)와 내부 네트워크 Adapter를 하나씩 붙인다. 이 파일은 내부 네트워크 쪽만 설정한다. 기본 Gateway는 NAT 쪽에만 둔다.

1. `ip link`로 내부 네트워크 쪽 인터페이스 이름을 확인하고, 파일의 `ens3`가 다르면 바꾼다.
2. Host 이름을 정한다: `sudo hostnamectl set-hostname web-1`
3. 파일을 `/etc/netplan/60-lab.yaml`로 복사한 뒤 적용한다.

```
ubuntu@web-1:~$ sudo chmod 600 /etc/netplan/60-lab.yaml
ubuntu@web-1:~$ sudo netplan apply
ubuntu@web-1:~$ ip -br addr
ubuntu@web-1:~$ ping -c 2 10.0.1.12
```

## 주의

- VM을 복제했다면 Hypervisor가 MAC 주소를 새로 만들게 하고, Host 이름도 바꾼다.
- 클라이언트를 Host PC가 맡으면 클라이언트 파일은 쓰지 않는다. Host 전용 네트워크의 주소가 10.0.1.50과 다르면 책의 클라이언트 주소를 바꿔 읽는다.
