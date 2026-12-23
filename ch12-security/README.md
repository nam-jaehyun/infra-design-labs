# 12장 열린 포트 줄이고 SSH 잠그기

서버마다 ufw로 받을 연결만 열고, SSH는 Key 인증만 받게 하며, 배포 계정에는 명령 하나만 허용한다. 책 12.7절.

## 필요한 서버

lb-1, web-1, web-2, cache-1이 이미 설치되어 있어야 한다. Apache, Nginx, Redis가 동작하고 있어야 한다. 꺼 두었다면 lb-1에서 `sudo systemctl enable --now nginx`, cache-1에서 `sudo systemctl enable --now redis-server`로 다시 켠다.

| Host | 주소 | 받을 연결 |
|---|---|---|
| lb-1 | 10.0.1.10 | 22 (클라이언트에서만), 80, 443 |
| web-1 | 10.0.1.11 | 22 (클라이언트에서만), 80 (lb-1에서만) |
| web-2 | 10.0.1.12 | 22 (클라이언트에서만), 80 (lb-1에서만) |
| cache-1 | 10.0.1.21 | 22 (클라이언트에서만), 6379 (web-1, web-2에서만) |
| 클라이언트 | 10.0.1.50 | 관리 Host 역할 |

## 파일

| 저장소의 파일 | 놓을 위치 | 서버 |
|---|---|---|
| `all-servers/etc/ssh/sshd_config.d/10-hardening.conf` | `/etc/ssh/sshd_config.d/10-hardening.conf` | 모든 서버 |
| `lb-1/etc/sudoers.d/deploy` | `/etc/sudoers.d/deploy` (소유자 root, 권한 0440) | lb-1 |

`/etc/ssh/sshd_config` 본문은 고치지 않는다. 본문 첫머리가 `sshd_config.d/*.conf`를 이름 순서로 읽고 처음 읽은 값을 쓰므로, `50-cloud-init.conf`보다 앞서는 `10-`으로 시작하는 이름을 쓴다.

## 실행 순서

1. 열린 포트 점검: 각 서버에서 `sudo ss -tulpn`, 클라이언트에서 `nc -vz -w 3 10.0.1.11 80` (지금은 `succeeded!`).
2. ufw: SSH Session을 하나 더 열어 두고, 22번 허용을 가장 먼저 추가한다. 끊기면 Hypervisor Console에서 `sudo ufw disable`.
   ```
   # lb-1
   sudo ufw default deny incoming
   sudo ufw default allow outgoing
   sudo ufw allow from 10.0.1.50 to any port 22 proto tcp
   sudo ufw allow 80/tcp
   sudo ufw allow 443/tcp
   sudo ufw show added
   sudo ufw enable
   sudo ufw status

   # web-1, web-2
   sudo ufw allow from 10.0.1.50 to any port 22 proto tcp
   sudo ufw allow from 10.0.1.10 to any port 80 proto tcp
   sudo ufw enable

   # cache-1
   sudo ufw allow from 10.0.1.50 to any port 22 proto tcp
   sudo ufw allow from 10.0.1.11 to any port 6379 proto tcp
   sudo ufw allow from 10.0.1.12 to any port 6379 proto tcp
   sudo ufw enable
   ```
3. 확인: 클라이언트의 `nc -vz -w 3 10.0.1.11 80`은 `timed out`, lb-1의 `curl -s -o /dev/null -w '%{http_code}\n' http://10.0.1.11/`은 `200`, 클라이언트의 `curl -sk https://10.0.1.10/admin/`은 `<h1>web-2</h1>`, web-1에 `sudo apt install redis-tools -y`로 redis-cli를 설치한 뒤 `redis-cli -h 10.0.1.21 -a <password> --no-auth-warning ping`은 `PONG`.
4. SSH Key 등록 (클라이언트). 마지막 명령이 비밀번호 없이 `web-1`을 출력해야 한다. 다른 서버에도 `ssh-copy-id`를 실행한다.
   ```
   ssh-keygen -t ed25519
   ssh-copy-id ubuntu@10.0.1.11
   ssh -o PasswordAuthentication=no ubuntu@10.0.1.11 hostname
   ```
5. SSH 설정 (모든 서버). Key 접속을 확인한 뒤에만 한다.
   ```
   sudo cp all-servers/etc/ssh/sshd_config.d/10-hardening.conf /etc/ssh/sshd_config.d/
   sudo sshd -t
   sudo sshd -T | grep -E '^(passwordauth|kbdinteractive|permitroot)'
   sudo systemctl restart ssh
   ```
   기존 Session을 닫지 않은 채 새 Terminal에서 `ssh -o PubkeyAuthentication=no ubuntu@10.0.1.11`을 실행해 `ubuntu@10.0.1.11: Permission denied (publickey).`를 확인한다.
6. 배포 계정 (lb-1). 책처럼 `sudo visudo -f /etc/sudoers.d/deploy`로 한 줄을 써도 되고, 저장소 파일을 복사해도 된다.
   ```
   sudo useradd -m -s /bin/bash deploy
   sudo install -o root -g root -m 0440 lb-1/etc/sudoers.d/deploy /etc/sudoers.d/deploy
   sudo visudo -c
   sudo -l -U deploy
   ```

## 정리

```
# 모든 서버
sudo ufw --force reset
# lb-1
sudo rm /etc/sudoers.d/deploy && sudo userdel -r deploy
```

`sudo ufw status`가 `Status: inactive`를 출력하면 끝이다. ufw를 켜 둔 채로 두면 Keepalived(VRRP, IP 프로토콜 112)와 k3s가 막힌다. SSH 설정은 남겨 두기를 권한다. 되돌리려면 `10-hardening.conf`를 지우고 `sudo systemctl restart ssh`.

## 주의

- 순서를 지킨다: ufw는 22번 허용을 먼저, SSH는 Key 접속 확인을 먼저. 순서가 바뀌면 서버에 들어갈 방법이 사라진다.
- Private Key(`~/.ssh/id_ed25519`)는 이 저장소에 넣지 않는다.
- sudoers 파일은 반드시 `visudo -c`로 검사한다. 문법이 틀리면 sudo 자체가 동작하지 않는다.
