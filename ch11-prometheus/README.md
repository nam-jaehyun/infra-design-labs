# 11장 Prometheus로 지표 모으고 알림 받기

lb-1의 Prometheus가 세 서버의 node_exporter에서 15초마다 지표를 가져가고, 1분 넘게 가져오지 못하면 알림(InstanceDown)을 띄운다. 책 11.7절.

## 필요한 서버

lb-1, web-1, web-2 세 서버가 이미 설치되어 있어야 한다. Ubuntu 24.04 LTS, web-1과 web-2의 80 포트에서 Apache가 동작하고 있어야 한다.

| Host | 주소 | 설치할 Package | 여는 포트 |
|---|---|---|---|
| lb-1 | 10.0.1.10 | prometheus, prometheus-node-exporter | 9090, 9100 |
| web-1 | 10.0.1.11 | prometheus-node-exporter | 9100 |
| web-2 | 10.0.1.12 | prometheus-node-exporter | 9100 |

## 파일

| 저장소의 파일 | 놓을 위치 (lb-1) | 비고 |
|---|---|---|
| `lb-1/etc/prometheus/prometheus.yml` | `/etc/prometheus/prometheus.yml` | 전체 파일. Package 기본 설정을 이 파일로 바꾼다 |
| `lb-1/etc/prometheus/rules/tickets.yml` | `/etc/prometheus/rules/tickets.yml` | 알림 규칙 |

`prometheus.yml`은 책에 실린 바뀌는 부분(global, rule_files, node 작업)에, Package 기본값인 alerting(localhost:9093)과 prometheus 작업(localhost:9090)을 남긴 전체 파일이다. 기본 설정의 주석과 external_labels는 뺐다.

## 실행 순서

1. 세 서버에 node_exporter를 설치하고 확인한다.
   ```
   sudo apt install prometheus-node-exporter -y
   systemctl is-active prometheus-node-exporter
   curl -s localhost:9100/metrics | grep '^node_load1 '
   ```
2. lb-1에 Prometheus를 설치하고 두 파일을 복사한다.
   ```
   sudo apt install prometheus -y
   sudo mkdir -p /etc/prometheus/rules
   sudo cp lb-1/etc/prometheus/prometheus.yml /etc/prometheus/prometheus.yml
   sudo cp lb-1/etc/prometheus/rules/tickets.yml /etc/prometheus/rules/tickets.yml
   ```
3. 검사하고 다시 시작한다. `SUCCESS: 1 rules found`가 나와야 한다.
   ```
   promtool check config /etc/prometheus/prometheus.yml
   sudo systemctl restart prometheus
   ```
4. 확인: 세 대상의 `up`이 1이다.
   ```
   curl -s localhost:9090/api/v1/query --data-urlencode 'query=up{job="node"}'
   ```
5. 장애 실험 1: web-2에서 `sudo systemctl stop prometheus-node-exporter`를 실행하고, lb-1에서 `curl -s localhost:9090/api/v1/alerts`를 30초 뒤(pending)와 1분 30초 뒤(firing)에 조회한다. web-2에서 `sudo systemctl start prometheus-node-exporter`로 되돌린다.
6. 장애 실험 2: web-2에서 `sudo systemctl stop apache2`를 실행한다. 2분을 기다려도 알림은 울리지 않는다. `sudo systemctl start apache2`로 되돌린다.

브라우저로 볼 때는 `http://10.0.1.10:9090/classic/graph`를 연다.

## 정리

```
# lb-1
sudo systemctl disable --now prometheus prometheus-node-exporter
# web-1, web-2
sudo systemctl disable --now prometheus-node-exporter
```

설정 파일과 규칙 파일은 남겨 둔다.

## 주의

- 9090과 9100 포트에는 인증이 없다. 실습망(10.0.1.0/24) 밖에 열지 않는다.
