# 8장 Nginx Reverse Proxy, TLS 종료, stream 중계

8.7절(Nginx로 경로 나누기와 TLS 종료)과 8.8절(stream 중계와 장애 실험)의 설정 파일이다. 클라이언트는 lb-1(10.0.1.10)에만 접속하고, lb-1의 Nginx가 web-1과 web-2로 나눈다.

## 필요한 서버

| Host | 주소 | 역할 | Package |
|---|---|---|---|
| lb-1 | 10.0.1.10 | Nginx (:80, :443, :8080) | nginx, libnginx-mod-stream |
| web-1 | 10.0.1.11 | Apache :80, Flask API :5000 | apache2, python3-flask |
| web-2 | 10.0.1.12 | Apache :80 (관리자 페이지) | apache2 |
| 클라이언트 | 10.0.1.50 | curl | curl |

HAProxy가 설치되어 있다면 먼저 중지한다.

## 파일

| 파일 | 놓을 위치 | 절의 단계 |
|---|---|---|
| `lb-1/etc/nginx/sites-available/priority-test` | lb-1의 `/etc/nginx/sites-available/priority-test` | location 매칭 실험 |
| `lb-1/etc/nginx/sites-available/basic-proxy` | 같은 디렉터리 | 가장 단순한 Reverse Proxy |
| `lb-1/etc/nginx/sites-available/http-lb` | 같은 디렉터리 | upstream으로 가중치 분산 |
| `lb-1/etc/nginx/sites-available/service-proxy.http-only` | 같은 디렉터리에 **`service-proxy`라는 이름으로** | Subpath로 서비스 나누기 |
| `lb-1/etc/nginx/sites-available/service-proxy` | 같은 디렉터리 (앞 파일을 덮어쓴다) | 자체 서명 인증서로 TLS 종료 (최종) |
| `lb-1/etc/nginx/nginx.conf.append-stream` | lb-1의 `/etc/nginx/nginx.conf` **끝에, http Block 밖에** 덧붙인다 | 8.8절 stream |
| `web-1/home/ubuntu/api-server/app.py` | web-1의 `/home/ubuntu/api-server/app.py` | Flask API |
| `web-1/etc/systemd/system/api-server.service` | web-1의 `/etc/systemd/system/api-server.service` | Flask API |

인증서와 Private Key(`/etc/nginx/ssl/nginx.crt`, `nginx.key`)는 저장소에 없다. 8.7절의 `openssl req` 명령으로 lb-1에서 직접 만든다.

## 실행 순서

사이트는 한 번에 하나만 켠다. 켜는 절차는 매번 같다.

```
$ sudo ln -s /etc/nginx/sites-available/<사이트> /etc/nginx/sites-enabled/
$ sudo nginx -t
$ sudo systemctl reload nginx
```

8.7절
1. web-1, web-2: `sudo apt update && sudo apt install apache2 -y`, 서버마다 다른 `index.html`
2. lb-1: `sudo apt update && sudo apt install nginx -y`
3. location 매칭: `sudo unlink /etc/nginx/sites-enabled/default` 후 `priority-test`를 켠다. 확인: `curl 10.0.1.10/api` 등 (<표 8-6>)
4. `sudo unlink /etc/nginx/sites-enabled/priority-test` 후 `basic-proxy`를 켠다. 확인: `curl http://10.0.1.10/` → `<h1>web-2</h1>`
5. `basic-proxy`를 unlink하고 `http-lb`를 켠다. 확인: `for i in {1..10}; do curl 10.0.1.10; done` (약 3:1)
6. web-1: `sudo apt install python3-flask -y`, app.py와 api-server.service를 놓고 `sudo systemctl daemon-reload`, `sudo systemctl enable --now api-server`. 확인: `curl localhost:5000/api/users`
7. `http-lb`를 unlink하고 `service-proxy.http-only`의 내용으로 `service-proxy`를 켠다. 확인: `curl 10.0.1.10/api-server/users`, `curl 10.0.1.10/admin/`
8. lb-1에서 인증서를 만들고(`sudo mkdir /etc/nginx/ssl`, `openssl req ...`, `sudo chmod 600 /etc/nginx/ssl/nginx.key`), `service-proxy`를 최종 파일로 바꾼 뒤 `nginx -t`, reload. 확인: `curl -k https://10.0.1.10/admin/`, `curl -I http://10.0.1.10/admin/` (301)

8.8절
1. lb-1: `sudo apt install libnginx-mod-stream -y`, `nginx.conf.append-stream`을 nginx.conf 끝에 덧붙인다.
2. `sudo nginx -t && sudo systemctl reload nginx`, `ss -ltn | grep 8080`
3. 장애 실험: `for i in {1..3}; do curl 10.0.1.10:8080; done`, web-1에서 `sudo systemctl stop apache2`, 다시 요청 → 모두 web-2, `sudo systemctl start apache2`. 다시 시작한 뒤 10초쯤(stream upstream의 기본 `fail_timeout=10s`) 지나 요청하면 web-1이 다시 섞인다

## 정리 (실습 뒤에)

```
$ sudo systemctl disable --now api-server    # web-1
$ sudo systemctl disable --now nginx         # lb-1
```

설정 파일은 지우지 않는다.

## 주의

- 자체 서명 인증서의 Private Key는 저장소에 올리지 않는다.
- 이 설정은 실습용이다. 관리자 경로(`/admin/`)에 접근 제한이 없다.
