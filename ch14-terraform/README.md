# 14장 Terraform으로 만드는 인프라 (AWS)

14.4절, 14.5절, 14.6절, 14.7절의 Terraform 코드 전체다. 모든 Resource는 자기 AWS 계정의 서울 Region(ap-northeast-2)에 만든다.

## 필요한 것

- 자기 컴퓨터 (Ubuntu 24.04, WSL, macOS)에 Terraform v1.13 이상 (설치는 14.6절 1단계)
- AWS 계정과 실습용 IAM 사용자 terraform-test (AmazonEC2FullAccess), 그 사용자의 Access Key
- 격리된 실습 계정에서만 위 권한을 사용한다. 가능하면 IAM Identity Center 또는 역할의 임시 자격증명을 사용하고, 필요한 권한만 부여한다. 임시 자격증명은 AWS_SESSION_TOKEN도 함께 설정한다. Key는 파일에 적지 않고 환경 변수로 넣는다.

```
$  export AWS_ACCESS_KEY_ID="<Access-Key>"
$  export AWS_SECRET_ACCESS_KEY="<Secret-Key>"
```

## 폴더와 책의 절

| 폴더 | 책의 절 | 만드는 것 |
|---|---|---|
| `terraform/` | 14.1~14.3절, 14.6절 | VPC 10.0.0.0/16, Subnet 10.0.1.0/24, test_vm 1대 |
| `terraform-14.4/` | 14.4절 | `terraform/`에 변수, user_data, count와 List를 더한 마지막 상태 (VM 3대: tickets-web, tickets-cache, tickets-db) |
| `terraform-3tier/` | 14.5절 | VPC, Subnet 2개(10.0.1.0/24, 10.0.2.0/24), web-1, web-2, cache-1, db-1 |
| `terraform-aws/` | 14.7절 | VPC, Public Subnet, IGW, Route Table, Security Group, Key Pair, web-1 (공인 IP) |

### terraform/ (14.6절)

| 파일 | 책 |
|---|---|
| `provider.tf` | 14.1절 provider.tf (1), (2) |
| `data.tf` | 14.2절 data.tf (AMI 조회, 가용 영역) |
| `network.tf` | 14.2절 network.tf |
| `testvm.tf` | 14.2절 testvm.tf |

14.6절의 단계에 맞춰 파일을 하나씩 넣는다. 1단계에서는 `provider.tf`만, 2단계에서 `data.tf`, 3단계에서 `network.tf`, 4단계에서 `testvm.tf`를 넣는다.

### terraform-14.4/ (14.4절)

14.4절은 `terraform/` 디렉터리에서 testvm.tf를 고쳐 가며 진행한다. 이 폴더는 그 마지막 상태다. 중간 단계(변수만 넣은 상태, `vm_count`를 쓰는 상태)는 책의 코드대로 고쳐 가며 따라 한다.

- `testvm.tf`: count = length(var.server_roles), user_data, 변수 참조
- `variables.tf`: project, instance_type, root_volume_size, server_roles (vm_count는 주석으로 남겨 두었다)
- `outputs.tf`: vm_id, vm_ip_address, vm_name (count를 붙인 뒤라 `[*]`를 쓴다)
- `terraform.tfvars.example`: `cp terraform.tfvars.example terraform.tfvars`로 복사해 쓴다.

count를 붙이기 전의 `terraform output -raw vm_ip_address`는 output이 문자열 하나일 때만 동작한다. count를 붙인 뒤에는 `terraform output vm_ip_address`로 List를 본다.

### terraform-3tier/ (14.5절)

```
terraform-3tier/
  main.tf  provider.tf  data.tf  network.tf  variables.tf  outputs.tf
  modules/web/       main.tf variables.tf outputs.tf
  modules/cache/     main.tf variables.tf outputs.tf
  modules/database/  main.tf variables.tf outputs.tf
```

`provider.tf`와 `data.tf`는 `terraform/`의 것과 같다.

### terraform-aws/ (14.7절)

`provider.tf`(aws, tls, local), `data.tf`(14.6절과 같음), `vpc.tf`, `security.tf`, `keypair.tf`, `ec2.tf`, `outputs.tf`. 책의 디렉터리 목록과 같다.

## 실행 순서

디렉터리마다 따로 실행하므로 State도 따로 생긴다. 한 실습을 destroy한 뒤 다음 실습으로 넘어간다.

```
$ cd terraform          # 또는 terraform-3tier, terraform-aws
$ terraform init
$ terraform plan
$ terraform apply
```

| 폴더 | plan 요약 줄 |
|---|---|
| `terraform/` 3단계 (network.tf까지) | `Plan: 2 to add` |
| `terraform/` 4단계 (testvm.tf 추가) | `Plan: 1 to add` |
| `terraform-3tier/` | `Plan: 7 to add` |
| `terraform-aws/` | `Plan: 10 to add` |

14.7절은 실행 전에 security.tf의 SSH 예시 주소를 본인의 공인 IPv4/32로 바꾼다. 접속은 output의 ssh_command를 그대로 쓴다.

```
$ ssh -i terraform-key.pem ubuntu@<instance_public_ip>
```

## 정리

```
$ terraform destroy
```

destroy 뒤에는 EC2 Console(서울 Region)에서 Instance, EBS Volume, Elastic IP가 남지 않았는지 확인한다. 책의 실습을 모두 마치면 IAM에서 실습용 Access Key를 비활성화하고 사용자를 지운다.

## 주의

- 요금: 켜 둔 Instance와 Volume에는 요금이 붙는다. 실습이 끝나면 바로 destroy한다. 14.5절은 t3.micro 4대(vCPU 8개)를 쓰므로 새 계정의 vCPU 한도에 걸릴 수 있다.
- Key: Access Key를 .tf 파일에 적지 않는다. `terraform.tfvars`, `terraform.tfstate`, `.terraform/`, `*.pem`은 Git에 올리지 않는다 (저장소의 .gitignore에 들어 있다).
- 14.7절의 `terraform-key.pem`과 State 파일 및 백업본에는 Private Key가 평문으로 들어 있다. 공유하지 않는다. 운영환경에서는 Terraform 밖에서 생성한 개인키를 안전하게 보관하고 공개키만 등록한다.
- 14.7절의 Security Group은 SSH 22번을 문서용 예시 198.51.100.25/32로 제한한다. 적용 전에 반드시 본인의 관리자 공인 IPv4/32로 교체한다. HTTP 80번만 전체에 허용한다.
