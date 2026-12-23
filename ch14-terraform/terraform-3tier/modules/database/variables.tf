# modules/database/variables.tf (14.5절)
variable "name" { type = string }
variable "private_ip" { type = string }
variable "ami_id" { type = string }
variable "instance_type" { type = string }
variable "subnet_id" { type = string }
variable "root_volume_size" {
  type    = number
  default = 30
}
