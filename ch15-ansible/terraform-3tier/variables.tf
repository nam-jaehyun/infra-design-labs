# variables.tf (14.5절 + 15.6절)
variable "instance_type" {
  type    = string
  default = "t3.micro"
}

# 15.6절: ansible-1에 SSH 접속을 허용할 자기 컴퓨터의 공인 주소 (예: "198.51.100.7/32")
# 값은 terraform.tfvars에 넣는다 (terraform.tfvars.example 참고).
variable "my_ip_cidr" {
  type = string
}
