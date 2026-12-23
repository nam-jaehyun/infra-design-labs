# terraform-3tier/outputs.tf (14.5절)
output "web_ips" { value = module.web.instance_ips }
output "cache_ip" { value = module.cache.instance_ip }
output "db_ip" { value = module.database.instance_ip }
output "all_ips" {
  value = concat(module.web.instance_ips,
  [module.cache.instance_ip, module.database.instance_ip])
}
