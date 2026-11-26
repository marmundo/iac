terraform {
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

resource "local_file" "vlan" {
  for_each = var.vlans
  filename = "${path.module}/saida/vlan${each.key}.cfg"
  content = templatefile("${path.module}/templates/vlan.tftpl", {
    id   = each.key
    nome = each.value
  })
}
