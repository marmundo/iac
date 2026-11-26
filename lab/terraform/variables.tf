# =============================================================================
# variables.tf - Entradas do projeto
#
# Variáveis são "parâmetros" da infraestrutura. Separá-las do main.tf permite
# mudar valores sem mexer na lógica. Cada variável pode ser sobrescrita de
# três formas (a última vence da lista abaixo):
#   1. default no próprio arquivo (o que está aqui)
#   2. arquivo terraform.tfvars (ou *.auto.tfvars)
#   3. linha de comando: terraform apply -var 'sub_rede=10.20.0.0/24'
#
# Campos de uma variável:
#   - description: texto de ajuda para quem lê o código
#   - type:        tipo esperado; o Terraform recusa valores de outro tipo
#   - default:     valor usado quando nada mais for informado
#                  (sem default, o Terraform pergunta no terminal)
#
# Uso no código: var.<nome>, por exemplo var.sub_rede
# =============================================================================


# Caminho da chave pública SSH. Ela é copiada para a imagem do host para que
# você entre nos containers sem senha. O "~" é expandido em main.tf com
# pathexpand().
variable "chave_publica" {
  description = "Chave pública SSH que será autorizada nos hosts"
  type        = string
  default     = "~/.ssh/iac_lab.pub"
}

# Sub-rede da rede Docker. Precisa estar no formato CIDR (endereço/máscara).
# /24 significa que os três primeiros blocos (10.10.10) são da rede e o último
# é o endereço do host.
variable "sub_rede" {
  description = "Sub-rede da rede Docker do laboratório"
  type        = string
  default     = "10.10.10.0/24"
}

# Lista de hosts do laboratório. É um MAPA (map): a chave é o nome do host
# e o valor é um OBJETO com os atributos de cada host.
#
#   nome = { ip = "...", porta_ssh = <número>, grupo = "..." }
#
#   - ip:        IP fixo do host dentro da rede rede_lab
#   - porta_ssh: porta da SUA máquina que aponta para o SSH do container
#   - grupo:     "web" ou "db"; usado para montar os grupos do Ansible
#                (veja templates/inventory.tftpl)
#
# Para ADICIONAR um host, basta incluir uma linha aqui. Exemplo:
#   web3 = { ip = "10.10.10.14", porta_ssh = 2204, grupo = "web" }
# Depois rode `terraform apply`: o container, o IP e a entrada no inventário
# do Ansible são criados automaticamente, pois main.tf usa for_each sobre
# este mapa.
#
# Cuidados ao editar:
#   - ip deve estar dentro de sub_rede
#   - porta_ssh não pode repetir entre hosts nem ser uma porta já em uso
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
