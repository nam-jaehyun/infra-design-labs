# ansible.tf (15.6절): Control Node ansible-1
resource "aws_instance" "ansible" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.web.id
  private_ip                  = "10.0.1.5"
  vpc_security_group_ids      = [aws_security_group.ansible.id]
  associate_public_ip_address = true
  key_name                    = aws_key_pair.terraform_key.key_name
  tags                        = { Name = "ansible-1" }
}
