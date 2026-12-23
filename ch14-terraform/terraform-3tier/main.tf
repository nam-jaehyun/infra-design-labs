# terraform-3tier/main.tf (14.5절): Module 호출
module "web" {
  source        = "./modules/web"
  name_prefix   = "web"
  private_ips   = ["10.0.1.11", "10.0.1.12"]
  ami_id        = data.aws_ami.ubuntu.id
  instance_type = var.instance_type
  subnet_id     = aws_subnet.web.id
}

module "cache" {
  source        = "./modules/cache"
  name          = "cache-1"
  private_ip    = "10.0.1.21"
  ami_id        = data.aws_ami.ubuntu.id
  instance_type = var.instance_type
  subnet_id     = aws_subnet.web.id
}

module "database" {
  source           = "./modules/database"
  name             = "db-1"
  private_ip       = "10.0.2.11"
  subnet_id        = aws_subnet.db.id
  root_volume_size = 30
  ami_id           = data.aws_ami.ubuntu.id
  instance_type    = var.instance_type
}
