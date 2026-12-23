# modules/database/main.tf (14.5절)
resource "aws_instance" "db" {
  ami           = var.ami_id
  instance_type = var.instance_type
  subnet_id     = var.subnet_id
  private_ip    = var.private_ip
  root_block_device {
    volume_size = var.root_volume_size
  }
  tags = { Name = var.name }
}
