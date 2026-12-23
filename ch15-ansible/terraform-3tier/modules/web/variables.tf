# modules/web/variables.tf (14.5절 + 15.6절)
variable "name_prefix" { type = string }
variable "private_ips" { type = list(string) }
variable "ami_id" { type = string }
variable "instance_type" { type = string }
variable "subnet_id" { type = string }
variable "root_volume_size" {
  type    = number
  default = 8
}

# 15.6절에서 더하는 변수
variable "key_name" { type = string }
variable "vpc_security_group_ids" { type = list(string) }
variable "associate_public_ip_address" {
  type    = bool
  default = false
}
