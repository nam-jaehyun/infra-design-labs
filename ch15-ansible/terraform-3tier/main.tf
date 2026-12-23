# terraform-3tier/main.tf (14.5절 + 15.6절)
# 15.6절에서 key_name, vpc_security_group_ids, associate_public_ip_address를 더했다.
module "web" {
  source                      = "./modules/web"
  name_prefix                 = "web"
  private_ips                 = ["10.0.1.11", "10.0.1.12"]
  ami_id                      = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.web.id
  key_name                    = aws_key_pair.terraform_key.key_name
  vpc_security_group_ids      = [aws_security_group.web.id]
  associate_public_ip_address = true
}

module "cache" {
  source                      = "./modules/cache"
  name                        = "cache-1"
  private_ip                  = "10.0.1.21"
  ami_id                      = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.web.id
  key_name                    = aws_key_pair.terraform_key.key_name
  vpc_security_group_ids      = [aws_security_group.cache.id]
  associate_public_ip_address = true
}

module "database" {
  source                      = "./modules/database"
  name                        = "db-1"
  private_ip                  = "10.0.2.11"
  subnet_id                   = aws_subnet.db.id
  root_volume_size            = 30
  ami_id                      = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  key_name                    = aws_key_pair.terraform_key.key_name
  vpc_security_group_ids      = [aws_security_group.db.id]
  associate_public_ip_address = true
}
