# testvm.tf (14.2절)
resource "aws_instance" "test_vm" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = "t3.micro"
  subnet_id     = aws_subnet.web.id
  tags          = { Name = "terraform-testvm" }
}
