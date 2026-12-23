[webservers]
%{ for idx, ip in web_ips ~}
web-${idx + 1} ansible_host=${ip}
%{ endfor ~}
[cacheservers]
cache-1 ansible_host=${cache_ip}
[dbservers]
db-1 ansible_host=${db_ip}
[all:vars]
ansible_user=ubuntu
ansible_python_interpreter=/usr/bin/python3
