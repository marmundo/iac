# 1) Copia a chave pública para o contexto de build da imagem
resource "local_file" "authorized_keys" {
  filename = "${path.module}/image/authorized_keys"
  content  = file(pathexpand(var.chave_publica))
}

# 2) Imagem do host: Ubuntu + sshd + Python
resource "docker_image" "host" {
  name         = "host-rede:1.0"
  keep_locally = true

  build {
    context = "${path.module}/image"
    tag     = ["host-rede:1.0"]
  }

  depends_on = [local_file.authorized_keys]
}

# 3) Rede do laboratório
resource "docker_network" "lab" {
  name = "rede_lab"

  ipam_config {
    subnet  = var.sub_rede
    gateway = "10.10.10.1"
  }
}

# 4) Um container por host
resource "docker_container" "host" {
  for_each = var.hosts

  name     = each.key
  hostname = each.key
  image    = docker_image.host.image_id

  networks_advanced {
    name         = docker_network.lab.name
    ipv4_address = each.value.ip
  }

  ports {
    internal = 22
    external = each.value.porta_ssh
    ip       = "127.0.0.1"
  }
}

# 5) Inventário do Ansible gerado a partir dos mesmos dados
resource "local_file" "inventory" {
  filename = "${path.module}/../ansible/inventory.ini"
  content  = templatefile("${path.module}/templates/inventory.tftpl", { hosts = var.hosts })

  depends_on = [docker_container.host]
}
