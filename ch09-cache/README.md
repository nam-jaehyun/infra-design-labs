# 9장 Nginx HTTP Cache와 Redis 앱 Cache

9.8절(Nginx HTTP Cache)과 9.9절(Redis 앱 Cache)의 설정 파일과 앱 코드다. 응답에 2초 걸리는 web-1의 Flask Backend 앞에 cache-1의 Nginx Cache를, 뒤에 cache-1의 Redis Cache를 둔다.

## 필요한 서버

| Host | 주소 | 역할 | Package |
|---|---|---|---|
| web-1 | 10.0.1.11 | Flask Backend :5000 | python3-flask, python3-redis |
| cache-1 | 10.0.1.21 | Nginx :80, Redis :6379 | nginx, redis-server |

cache-1의 주소 설정은 `../common/netplan/cache-1/`을 쓴다. web-1에서 api-server가 실행 중이면 먼저 중지한다.

## 파일

9.8절 (`9.8-nginx-cache/`)

| 파일 | 놓을 위치 |
|---|---|
| `web-1/home/ubuntu/backend-app/app.py` | web-1의 `/home/ubuntu/backend-app/app.py` |
| `web-1/etc/systemd/system/backend-app.service` | web-1의 `/etc/systemd/system/backend-app.service` |
| `cache-1/etc/nginx/nginx.conf.http-snippet` | cache-1의 `/etc/nginx/nginx.conf`, **http Block 안**에 넣는다 |
| `steps/backend-proxy.1-proxy` | cache-1의 `/etc/nginx/sites-available/backend-proxy` (Reverse Proxy 두기) |
| `steps/backend-proxy.2-cache` | 같은 파일을 덮어쓴다 (Proxy에 Cache 켜기) |
| `steps/backend-proxy.3-bypass` | 같은 파일을 덮어쓴다 (특정 요청의 Cache 우회) |
| `cache-1/etc/nginx/sites-available/backend-proxy` | 같은 파일을 덮어쓴다 (만료된 Cache로 응답하기, 최종) |

9.9절 (`9.9-redis/`)

| 파일 | 놓을 위치 |
|---|---|
| `cache-1/etc/redis/redis.conf.changes` | cache-1의 `/etc/redis/redis.conf`에서 같은 지시어(`bind`, `protected-mode`, `requirepass`)를 찾아 이 값으로 바꾼다 |
| `web-1/etc/backend-app/app.env.example` | web-1의 `/etc/backend-app/app.env` (이름을 바꾸고 `<password>`를 실제 값으로, 권한 600) |
| `web-1/etc/systemd/system/backend-app.service.d/override.conf` | `sudo systemctl edit backend-app`으로 열어 같은 내용을 쓴다 |
| `web-1/home/ubuntu/backend-app/app.py` | 9.8절의 app.py를 이 전체 파일로 바꾼다 (추가 부분은 주석으로 표시) |

## 실행 순서

9.8절
1. web-1: `sudo apt install python3-flask -y`, app.py와 backend-app.service를 놓고 `sudo systemctl daemon-reload`, `enable`, `start`. 확인: `time curl 10.0.1.11:5000/api/products` (약 2초)
2. cache-1: `sudo apt install nginx -y`, `backend-proxy.1-proxy`를 놓고 켠다.
   ```
   $ sudo ln -s /etc/nginx/sites-available/backend-proxy /etc/nginx/sites-enabled/
   $ sudo unlink /etc/nginx/sites-enabled/default
   $ sudo nginx -t && sudo systemctl reload nginx
   ```
   확인: `time curl http://localhost/api/products` (여전히 2초)
3. Cache 영역: nginx.conf의 http Block에 snippet을 넣고 `sudo mkdir -p /var/cache/nginx/api_cache`
4. `backend-proxy.2-cache`로 바꾸고 `sudo nginx -t && sudo systemctl reload nginx`. 확인: `time curl -I http://localhost/api/products` 두 번 → MISS, HIT
5. `backend-proxy.3-bypass`로 바꾸고 reload. 확인: `"http://localhost/api/products?nocache=1"` → BYPASS
6. 최종 `backend-proxy`로 바꾸고 reload. 4단계에서 10분 만료로 저장된 항목을 지운다: `sudo rm -rf /var/cache/nginx/api_cache/*`, `sudo systemctl restart nginx`. 한 번 요청해 1분짜리 Cache를 채운 뒤 web-1에서 `sudo systemctl stop backend-app`, 1분 넘게 기다려 요청 → STALE. `sudo systemctl start backend-app`

9.9절
1. cache-1: `sudo apt install redis-server -y`, redis.conf의 세 줄을 바꾸고 `sudo systemctl restart redis-server`. 확인: `ss -ltn | grep 6379`
2. cache-1: `redis-cli -a <password> --no-auth-warning`로 SET, GET, SETEX, TTL, HSET, EXPIRE 실습
3. web-1: `sudo mkdir -p /etc/backend-app`, app.env 작성, `sudo chmod 600 /etc/backend-app/app.env`, `sudo systemctl edit backend-app`
4. web-1: `sudo apt install python3-redis -y`, app.py를 바꾸고 `sudo systemctl restart backend-app`
5. 확인: `curl localhost:5000/api/products-cached` 두 번 → `"source":"database"`, `"source":"redis"`
6. 두 Layer TTL 확인: cache-1의 `backend-proxy` server Block에 `9.9-redis/cache-1/etc/nginx/sites-available/backend-proxy.ttl-check-location`의 location을 더하고 `sudo nginx -t && sudo systemctl reload nginx`. 한 Terminal에서 `redis-cli -a <password> --no-auth-warning MONITOR`, 다른 Terminal에서 `curl -sI localhost/api/products-cached | grep X-Cache`를 두 번, 6초 뒤 한 번 → MISS, HIT, EXPIRED. MONITOR는 확인이 끝나면 Ctrl+C로 끈다.

## 정리

```
$ sudo systemctl disable --now backend-app            # web-1
$ sudo systemctl disable --now nginx redis-server     # cache-1
```

설정 파일은 남겨 둔다.

## 주의

- `<password>`는 자리 표시다. 실제 비밀번호를 넣은 `app.env`와 `redis.conf`는 저장소에 올리지 않는다.
- redis-server가 시작하지 않으면 원인은 `journalctl`이 아니라 `/var/log/redis/redis-server.log`에 남는다(예: `Could not create server TCP listening socket ... Cannot assign requested address`).
- Redis 6379 포트는 web-1(10.0.1.11)에서만 접속하게 한다. 외부에 그대로 열지 않는다.
- `nocache=1` 우회는 누구나 쓸 수 있으므로 공개 서비스에서는 내부 요청으로 제한한다.
- Ubuntu 24.04의 Flask 3은 JSON을 공백 없이 출력한다(`{"products":[{"id":1,...`). Redis에 저장되는 값(`json.dumps`)은 공백이 있다.
