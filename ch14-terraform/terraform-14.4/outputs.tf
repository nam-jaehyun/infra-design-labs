# outputs.tf (14.4절, count를 붙인 뒤의 형태)
output "vm_id" {
  value = aws_instance.test_vm[*].id
}

output "vm_ip_address" {
  value = aws_instance.test_vm[*].private_ip
}

output "vm_name" {
  value = aws_instance.test_vm[*].tags["Name"]
}
