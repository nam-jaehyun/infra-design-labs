# testvm.tf (14.4절을 마친 상태: 변수, user_data, count와 List)
resource "aws_instance" "test_vm" {
  count         = length(var.server_roles)
  ami           = data.aws_ami.ubuntu.id
  instance_type = var.instance_type
  subnet_id     = aws_subnet.web.id
  root_block_device {
    volume_size = var.root_volume_size
  }
  user_data = <<-EOT
    #cloud-config
    runcmd:
      - echo "Hello from Terraform!" | tee /tmp/terraform-test.txt
      - hostname | tee -a /tmp/terraform-test.txt
  EOT
  tags      = { Name = "${var.project}-${var.server_roles[count.index]}" }
}
