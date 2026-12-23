# inventory.tf (15.6절): inventory.tpl에 주소를 채워 inventory 파일을 쓴다
resource "local_file" "inventory" {
  content = templatefile("${path.module}/inventory.tpl", {
    web_ips  = module.web.instance_ips
    cache_ip = module.cache.instance_ip
    db_ip    = module.database.instance_ip
  })
  filename        = "${path.module}/inventory"
  file_permission = "0644"
}
