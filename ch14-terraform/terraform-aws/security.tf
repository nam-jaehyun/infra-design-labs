# security.tf (14.7절)
resource "aws_security_group" "web" {
  vpc_id = aws_vpc.main.id

  # Inbound 규칙: SSH(22)와 HTTP(80)
  # 문서용 예시 IPv4/32. 적용 전 반드시 본인 공인 IPv4/32로 교체한다.
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["198.51.100.25/32"]
  }
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Outbound 규칙: Terraform은 AWS의 기본 egress 규칙을 지우므로 직접 적는다
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = { Name = "terraform-web-sg" }
}
