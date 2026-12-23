# modules/web/outputs.tf (14.5절)
output "instance_ids" { value = aws_instance.web[*].id }
output "instance_ips" { value = aws_instance.web[*].private_ip }
output "instance_names" { value = aws_instance.web[*].tags["Name"] }
