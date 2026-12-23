# 15장 Ansible과 구성 관리 (AWS)

15.6절과 15.7절의 실습 파일 전체다. `../ch14-terraform/terraform-3tier/`에 Control Node와 접속 경로를 더해 VM 다섯 대를 만들고, Ansible로 웹(Nginx, Flask), Cache(Redis), DB(MariaDB)를 배포한다.

## 서버

| 역할 (그룹) | Host | 사설 주소 | 설치할 것 |
|---|---|---|---|
| Control Node | ansible-1 | 10.0.1.5 (공인 IP 있음) | Ansible |
| 웹 (webservers) | web-1, web-2 | 10.0.1.11, 10.0.1.12 | Nginx, Flask |
| Cache (cacheservers) | cache-1 | 10.0.1.21 | Redis |
| DB (dbservers) | db-1 | 10.0.2.11 | MariaDB |

모두 Ubuntu 24.04 LTS, 계정 `ubuntu`, SSH Key 인증. Terraform은 자기 컴퓨터에서, Ansible 명령은 ansible-1에서 실행한다.

## 파일과 놓을 위치

### terraform-3tier/ (자기 컴퓨터)

`../ch14-terraform/terraform-3tier/`에 15.6절에서 더하는 것을 모두 넣은 완성본이다. 이 폴더를 그대로 써도 되고, `../ch14-terraform/terraform-3tier/` 폴더에 아래 파일을 더해도 된다.

| 파일 | terraform-3tier에서 바뀐 것 |
|---|---|
| `provider.tf` | tls, local Provider 추가 (`../ch14-terraform/terraform-aws/`와 같음) |
| `network.tf` | Internet Gateway, Route Table, 두 Subnet 연결 추가 |
| `keypair.tf` | 새 파일. `../ch14-terraform/terraform-aws/`와 같음 (terraform-key.pem 생성) |
| `security.tf` | 새 파일. Security Group 넷 (ansible, web, cache, db) |
| `ansible.tf` | 새 파일. ansible-1 (10.0.1.5, 공인 IP) |
| `main.tf` | 세 Module에 key_name, vpc_security_group_ids, associate_public_ip_address 전달 |
| `modules/*/main.tf`, `modules/*/variables.tf` | 위 세 값을 받는 변수와 인자 추가 |
| `variables.tf` | `my_ip_cidr` 추가 (ansible-1에 SSH를 허용할 자기 공인 주소) |
| `terraform.tfvars.example` | `terraform.tfvars`로 복사해 `my_ip_cidr`를 채운다 |
| `outputs.tf` | `ansible_public_ip` 추가 |
| `inventory.tpl`, `inventory.tf` | Inventory Template과 그것을 채우는 `local_file` |

### ansible/ (ansible-1의 홈 디렉터리 `~/`)

| 파일 | 책 |
|---|---|
| `playbook.yml`, `templates/nginx.conf.j2` | 15.6절 첫 Playbook, Template, Handler |
| `site.yml` | 15.7절 |
| `roles/webserver/` | Nginx (Reverse Proxy 포함), Flask 앱 `files/app.py`, systemd 서비스, 환경 파일 |
| `roles/cache/` | Redis 설치, bind 주소, requirepass |
| `roles/database/` | MariaDB 설치, 사설 주소에서 대기, DB `tickets`와 계정 `tickets@10.0.1.%`, 예시 데이터 |
| `group_vars/all/vars.yml` | 세 Role이 함께 쓰는 값 (DB 이름, 접속 주소) |
| `group_vars/all/vault.yml.example` | Vault 파일의 형식 예. 실제 비밀번호는 넣지 않는다 |
| `inventory.example` | Terraform이 만드는 inventory 파일의 예 (참고용) |

## 실행 순서

### 15.6절

1. 자기 컴퓨터에서 VM 다섯 대를 만든다. 책은 inventory.tpl과 local_file을 나중에 더하지만, 이 폴더를 그대로 쓰면 첫 apply에서 inventory 파일까지 함께 생기고 두 번째 apply는 `No changes`가 된다.

   ```
   $ cd terraform-3tier
   $ cp terraform.tfvars.example terraform.tfvars   # my_ip_cidr를 자기 공인 주소로
   $ terraform init
   $ terraform apply
   $ ssh-add terraform-key.pem
   $ scp inventory ubuntu@$(terraform output -raw ansible_public_ip):~/
   $ ssh -A ubuntu@$(terraform output -raw ansible_public_ip)
   ```

2. 이 저장소의 `ansible/` 폴더 내용을 ansible-1의 `~/`로 복사한다 (예: 자기 컴퓨터에서 `scp -r ../ansible/* ubuntu@<ansible-1 공인 IP>:~/`). `group_vars/all/vault.yml`은 15.7절에서 만든다. group_vars를 미리 복사했으므로 `ansible-inventory --host` 출력에 vars.yml의 변수도 함께 나온다.
3. ansible-1에서 Ansible을 설치하고 연결을 확인한다.

   ```
   $ sudo hostnamectl set-hostname ansible-1
   $ sudo apt update
   $ sudo apt install ansible -y
   $ ssh-keyscan 10.0.1.11 10.0.1.12 10.0.1.21 10.0.2.11 >> ~/.ssh/known_hosts
   $ ansible-inventory -i inventory --host cache-1
   $ ansible webservers -i inventory -m ping -o
   $ ansible-playbook -i inventory playbook.yml
   ```

### 15.7절

1. 비밀 값을 Vault 파일로 만든다. 형식은 `vault.yml.example`과 같다.

   ```
   $ ansible-vault create group_vars/all/vault.yml
   ```

2. 3-Tier를 배포한다. Vault 파일을 풀어야 하므로 `--ask-vault-pass`를 붙인다.

   ```
   $ ansible-playbook -i inventory site.yml --ask-vault-pass
   $ WEB1=10.0.1.11
   $ time curl http://$WEB1/api/users-cached
   $ time curl http://$WEB1/api/users-cached
   ```

   첫 응답은 `"source": "database"`(약 2초), 두 번째는 `"source": "redis"`다. 60초 뒤에는 다시 DB를 조회한다.
3. 장애 실험은 책의 1~4 단계대로 한다. `group_vars/all/vault.yml`이 생긴 뒤에는 Ad-hoc 명령(`cat`, `service` 재시작), `ping`, `ansible-inventory`를 포함한 모든 ansible 명령에 `--ask-vault-pass`를 붙인다. 붙이지 않으면 `ERROR! Attempting to decrypt but no vault secrets found`로 멈춘다. web-1의 설정은 `sudo nano`로 연다.

DB 계정을 만드는 database Role은 `community.mysql` 컬렉션을 쓴다. Ubuntu 24.04의 `ansible` Package에 들어 있다. `ansible-core`만 설치했다면 `ansible-galaxy collection install community.mysql`로 설치한다.

## 정리

자기 컴퓨터의 terraform-3tier/에서 실행한다.

```
$ terraform destroy
```

Console에서 EC2 Instance, EBS Volume, Elastic IP가 남지 않았는지 확인하고, `ssh-add -d terraform-key.pem`으로 Agent에서 Key를 지운다.

## 주의

- 요금: VM 다섯 대가 켜져 있다. 실습이 끝나면 바로 destroy한다.
- `terraform-key.pem`, `terraform.tfstate`, `terraform.tfvars`, Terraform이 만든 `inventory`, `group_vars/all/vault.yml`은 Git에 올리지 않는다 (저장소의 .gitignore에 들어 있다). State에는 Private Key가 평문으로 들어 있다.
- Private Key는 ansible-1에 복사하지 않고 `ssh -A`(Agent 전달)로 쓴다. Agent 전달은 자기가 관리하는 서버에만 쓴다.
- ansible-1의 22번은 `my_ip_cidr`에서만 받는다. 0.0.0.0/0으로 바꾸지 않는다.
- Vault 비밀번호와 vault.yml의 값은 예시를 그대로 쓰지 않는다.
