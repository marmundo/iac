terraform {
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

resource "local_file" "ola" {
  filename = "${path.module}/ola.txt"
  content  = "Olá, Infraestrutura como Código!!\n"
}
