# modules/web/main.tf (14.5절 + 15.6절)
resource "aws_instance" "web" {
  count                       = length(var.private_ips)
  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  private_ip                  = var.private_ips[count.index]
  key_name                    = var.key_name
  vpc_security_group_ids      = var.vpc_security_group_ids
  associate_public_ip_address = var.associate_public_ip_address
  root_block_device {
    volume_size = var.root_volume_size
  }
  user_data = <<-EOT
    #cloud-config
    runcmd:
      - echo "Web Server ${count.index + 1}" | tee /tmp/example.txt
  EOT
  tags      = { Name = "${var.name_prefix}-${count.index + 1}" }
}
