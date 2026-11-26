variable "chave_publica" {
  description = "Chave pública SSH que será autorizada nos hosts"
  type        = string
  default     = "~/.ssh/iac_lab.pub"
}

variable "sub_rede" {
  description = "Sub-rede da rede Docker do laboratório"
  type        = string
  default     = "10.10.10.0/24"
}

variable "hosts" {
  description = "Hosts do laboratório"
  type = map(object({
    ip        = string
    porta_ssh = number
    grupo     = string
  }))
  default = {
    web1 = { ip = "10.10.10.11", porta_ssh = 2201, grupo = "web" }
    web2 = { ip = "10.10.10.12", porta_ssh = 2202, grupo = "web" }
    db1  = { ip = "10.10.10.13", porta_ssh = 2203, grupo = "db" }
  }
}
