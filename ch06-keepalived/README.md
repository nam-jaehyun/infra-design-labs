# 6장 Keepalived로 VIP 이중화

6.6절(Keepalived로 VIP 이중화)과 6.7절(Failover와 복구 실험)의 설정 파일이다. web-1(Active)과 web-2(Backup)가 VIP 10.0.1.100을 VRRP로 주고받는다.

## 필요한 서버

| Host | 주소 | 역할 |
|---|---|---|
| web-1 | 10.0.1.11 | Active, MASTER, priority 110 |
| web-2 | 10.0.1.12 | Backup, BACKUP, priority 100 |
| 클라이언트 | 10.0.1.50 | curl로 확인 |
| VIP | 10.0.1.100 | 평소 web-1, 장애 때 web-2 |

VM과 주소 설정은 `../common/netplan/`을 따른다. 두 서버는 같은 L2 네트워크에 있어야 한다.

## 파일

| 파일 | 놓을 위치 |
|---|---|
| `web-1/etc/keepalived/keepalived.conf` | web-1의 `/etc/keepalived/keepalived.conf` |
| `web-2/etc/keepalived/keepalived.conf` | web-2의 `/etc/keepalived/keepalived.conf` |

두 파일은 `state`와 `priority` 두 줄만 다르다. `interface ens3`는 `ip link`로 확인한 실제 이름으로 바꾼다.

## 실행 순서

6.6절
1. 두 서버에 Package 설치: `sudo apt update`, `sudo apt install apache2 keepalived -y`
2. 확인: `curl -s localhost | grep works`
3. 서버마다 다른 페이지: `echo "<h1>web-1</h1>" | sudo tee /var/www/html/index.html` (web-2는 `web-2`)
4. 인터페이스 이름 확인: `ip link`
5. 위 표대로 keepalived.conf를 복사한다.
6. 두 서버에서 `sudo systemctl restart keepalived`, `systemctl is-enabled keepalived`, `sudo journalctl -u keepalived -n 20 --no-pager`
7. 확인: 클라이언트에서 `curl 10.0.1.100` → `<h1>web-1</h1>`. `ip -br addr show ens3`로 VIP 위치 확인

6.7절
1. 두 서버에서 Log 창: `sudo journalctl -u keepalived -f`
2. 장애: web-1에서 `sudo systemctl stop keepalived.service`
3. 확인: web-2 Log에 `Entering MASTER STATE`, 클라이언트 `curl 10.0.1.100` → `<h1>web-2</h1>`
4. 복구: web-1에서 `sudo systemctl start keepalived.service`
5. 확인: `curl 10.0.1.100` → `<h1>web-1</h1>`, web-2의 `ip -br addr show ens3`에 10.0.1.100이 없음

## 정리 (실습 뒤에 반드시)

VIP 10.0.1.100을 다른 서버가 쓸 수 있도록 두 서버에서 Keepalived를 멈춘다. Apache와 페이지는 남겨 둔다.

```
ubuntu@web-1:~$ sudo systemctl disable --now keepalived
ubuntu@web-1:~$ ip -br addr show ens3
```

## 주의

- `authentication`/`auth_pass` Block은 넣지 않는다(6.6절 참고).
- Multicast가 막힌 환경에서는 동작하지 않는다. 이때는 `unicast_src_ip`, `unicast_peer`가 필요하다(이 저장소에는 없음).
- 두 서버가 모두 MASTER가 되면 <표 6-7>의 순서로 확인한다: `sudo tcpdump -ni ens3 ip proto 112`
