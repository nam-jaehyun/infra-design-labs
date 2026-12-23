# terraform-3tier/outputs.tf (14.5절 + 15.6절)
output "web_ips" { value = module.web.instance_ips }
output "cache_ip" { value = module.cache.instance_ip }
output "db_ip" { value = module.database.instance_ip }
output "all_ips" {
  value = concat(module.web.instance_ips,
  [module.cache.instance_ip, module.database.instance_ip])
}

# 15.6절에서 더하는 부분
output "ansible_public_ip" { value = aws_instance.ansible.public_ip }
