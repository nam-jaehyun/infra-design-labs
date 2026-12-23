# modules/cache/outputs.tf (14.5절)
output "instance_ip" { value = aws_instance.cache.private_ip }
output "instance_name" { value = aws_instance.cache.tags["Name"] }
