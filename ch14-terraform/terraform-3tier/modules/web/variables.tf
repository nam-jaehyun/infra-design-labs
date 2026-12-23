# modules/web/variables.tf (14.5절)
variable "name_prefix" { type = string }
variable "private_ips" { type = list(string) }
variable "ami_id" { type = string }
variable "instance_type" { type = string }
variable "subnet_id" { type = string }
variable "root_volume_size" {
  type    = number
  default = 8
}
