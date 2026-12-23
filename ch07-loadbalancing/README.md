# 7장 IPVS와 HAProxy로 부하 분산

7.6절(IPVS와 HAProxy로 두 대에 나눠 받기)의 설정 파일이다. lb-1이 VIP 10.0.1.100:80으로 받은 요청을 web-1과 web-2에 나눈다. IPVS는 `ipvsadm` 명령으로만 설정하므로 파일이 없고, HAProxy 설정만 파일로 둔다.

## 필요한 서버

| Host | 주소 | 역할 |
|---|---|---|
| lb-1 | 10.0.1.10 | IPVS, HAProxy, NAT Gateway. VIP 10.0.1.100을 ens3에 추가 |
| web-1 | 10.0.1.11 | Apache |
| web-2 | 10.0.1.12 | Apache |
| 클라이언트 | 10.0.1.50 | 브라우저로 통계 페이지 확인 |

web-1, web-2에서 Keepalived가 멈춰 있어야 한다. 실행 중이면 먼저 `sudo systemctl disable --now keepalived`로 멈춘다.

## 파일

| 파일 | 놓을 위치 |
|---|---|
| `lb-1/etc/haproxy/haproxy.cfg.append` | lb-1의 `/etc/haproxy/haproxy.cfg` **끝에 덧붙인다**. Package의 global, defaults 절은 그대로 둔다 |

덧붙이는 방법 예: `sudo tee -a /etc/haproxy/haproxy.cfg < haproxy.cfg.append`. 통계 페이지 Block은 기본 defaults 절의 `mode http`를 쓴다. 기본 설정을 지웠다면 `frontend stats`에 `mode http`를 넣는다.

## 실행 순서 (7.6절)

1. 웹 서버 준비(web-1, web-2): `sudo apt install apache2 -y`, 서버마다 다른 `index.html`, `sudo systemctl enable --now apache2`. 확인: `curl localhost`
2. 기본 Gateway(web-1, web-2): `sudo ip route replace default via 10.0.1.10`. 확인: `ip route show default`에 DHCP 줄(metric 100)과 metric 없는 `default via 10.0.1.10` 줄 두 개가 보이고, metric 없는 줄이 우선한다
3. IPVS 준비(lb-1): `sudo apt install ipvsadm -y`, `sudo sysctl -w net.ipv4.ip_forward=1`, `sudo modprobe -a ip_vs ip_vs_rr ip_vs_wrr`, `sudo ip addr add 10.0.1.100/24 dev ens3`
4. 가상 서비스 등록(lb-1):
   ```
   sudo ipvsadm -A -t 10.0.1.100:80 -s rr
   sudo ipvsadm -a -t 10.0.1.100:80 -r 10.0.1.11:80 -m
   sudo ipvsadm -a -t 10.0.1.100:80 -r 10.0.1.12:80 -m
   ```
   확인: `sudo ipvsadm -L -n`, `for i in {1..6}; do curl 10.0.1.100; done` (IPVS 시험은 lb-1에서 실행). 첫 응답은 마지막에 등록한 web-2일 수 있다. 순서보다 횟수를 본다
5. wrr 4:1: `sudo ipvsadm -E -t 10.0.1.100:80 -s wrr`, `-e ... -r 10.0.1.11:80 -m -w 4`, `-e ... -r 10.0.1.12:80 -m -w 1`
6. IPVS 장애 실험: web-1에서 `sudo systemctl stop apache2` 후 5번 curl → 4번 실패(curl 8.5: `Failed to connect to 10.0.1.100 port 80 after 0 ms: Couldn't connect to server`)
7. 초기화: `sudo ipvsadm -C`, web-1에서 `sudo systemctl start apache2`
8. HAProxy: `sudo apt install haproxy -y`, 위 파일을 덧붙이고 `haproxy -c -f /etc/haproxy/haproxy.cfg`, `sudo systemctl reload haproxy`
9. HAProxy 장애 실험: web-1 Apache 중지 후 6번 curl → 모두 web-2(중지 직후 약 6초 동안은 HAProxy의 `503 Service Unavailable`이 섞일 수 있다). 통계 페이지 `http://10.0.1.100:8080/stats`
10. 처리량: `sudo apt install wrk -y`, `wrk -t2 -c50 -d5s http://10.0.1.11/` (10.0.1.12, 10.0.1.100도 같은 조건)

## 정리 (실습 뒤에 반드시)

Nginx가 같은 80, 8080 포트를 쓸 수 있도록 HAProxy와 IPVS 설정을 되돌린다.

```
ubuntu@lb-1:~$ sudo systemctl disable --now haproxy
ubuntu@lb-1:~$ sudo ipvsadm -C
ubuntu@lb-1:~$ sudo ip addr del 10.0.1.100/24 dev ens3
ubuntu@web-1:~$ sudo ip route del default via 10.0.1.10
```

마지막 줄은 web-2에서도 실행한다. `ip route show default`에 DHCP 줄 하나만 남고, lb-1의 `ss -ltn`에 80과 8080이 없으면 끝이다.

## 주의

- 통계 페이지에는 인증이 없다. 실습 네트워크 밖에 열지 않는다.
- Gateway 변경 중에는 웹 서버의 `apt`가 인터넷에 닿지 않는다. Package는 먼저 설치한다.
