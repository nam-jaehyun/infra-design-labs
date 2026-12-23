# variables.tf (14.4절)
variable "project" {
  type = string
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "root_volume_size" {
  type    = number
  default = 8
}

# count와 List 소절에서 vm_count로 시작해 server_roles로 바꾼다.
# vm_count를 쓰는 단계를 따라 할 때는 아래 주석을 풀고 testvm.tf의 count를 var.vm_count로 바꾼다.
# variable "vm_count" {
#   type    = number
#   default = 2
# }

variable "server_roles" {
  type    = list(string)
  default = ["web", "cache", "db"]
}
