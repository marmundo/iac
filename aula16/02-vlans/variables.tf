variable "vlans" {
  description = "VLANs do laboratório (id => nome)"
  type        = map(string)
  default = {
    "10" = "servidores"
    "20" = "alunos"
    "30" = "visitantes"
  }
}
