# =============================================================================
# main.tf - Recursos do laboratório
#
# Este arquivo DESCREVE o estado desejado da infraestrutura (estilo
# declarativo): quais imagens, redes e containers devem existir. Você não diz
# "crie X, depois Y"; o Terraform calcula a ordem sozinho a partir das
# dependências entre os recursos.
#
# Grafo de dependências (quem depende de quem):
#
#   local_file.authorized_keys
#            |
#            v
#      docker_image.host ----------+
#                                  |
#   docker_network.lab ---+        |
#            |            |        |
#            v            v        v
#      docker_container.host (web1, web2, db1)
#                       |
#                       v
#           local_file.inventory  -> ../ansible/inventory.ini
#
# Sintaxe de recurso:
#   resource "<TIPO>" "<NOME_LOCAL>" { ... }
#   - TIPO vem do provider (ex.: docker_container é do provider "docker")
#   - NOME_LOCAL é só um apelido dentro deste projeto; ao referenciar, usa-se
#     TIPO.NOME_LOCAL.atributo (ex.: docker_network.lab.name)
# =============================================================================


# 1) Copia a chave pública para o contexto de build da imagem
#
# `file()` lê o conteúdo de um arquivo e devolve como texto.
# `pathexpand()` troca o "~" pelo caminho da sua pasta pessoal
# (ex.: ~/.ssh/iac_lab.pub -> /home/aluno/.ssh/iac_lab.pub).
# `var.chave_publica` vem de variables.tf.
#
# O resultado é gravado em image/authorized_keys, que o Dockerfile copia para
# dentro da imagem. É assim que a chave pública chega ao container, sem
# senha: o sshd dentro dele aceita quem tiver a chave privada correspondente.
#
# `${path.module}` é o diretório onde está este arquivo (lab/terraform).
# Usá-lo evita caminhos que dependem de onde você executou o `terraform`.
resource "local_file" "authorized_keys" {
  filename = "${path.module}/image/authorized_keys"
  content  = file(pathexpand(var.chave_publica))
}


# 2) Imagem do host: Ubuntu + sshd + Python
#
# Constrói a imagem Docker a partir de image/Dockerfile (veja o comentário
# desse arquivo para o detalhe de cada linha).
#
# - `name` e `tag` dão o nome "host-rede:1.0" à imagem gerada.
# - `keep_locally = true` mantém a imagem no Docker ao rodar `terraform destroy`;
#   assim o próximo `apply` não precisa reconstruir tudo.
# - `depends_on` é uma dependência EXPLÍCITA. Aqui não há referência direta
#   ao authorized_keys no bloco `build`, então dizemos ao Terraform: "só
#   construa a imagem depois de gerar o arquivo de chave", pois o Dockerfile
#   precisa dele no contexto de build.
#
# Dependência IMPLÍCITA x EXPLÍCITA:
#   - Implícita: quando um bloco usa um atributo de outro (ex.: abaixo,
#     `docker_image.host.image_id`). O Terraform deduz a ordem sozinho.
#   - Explícita: `depends_on`, usada quando a ligação não aparece em nenhum
#     atributo. Use só quando for necessário.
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
#
# Cria uma rede Docker do tipo bridge, com endereçamento fixo (IPAM):
#   - subnet  = 10.10.10.0/24 -> endereços de 10.10.10.1 a 10.10.10.254
#   - gateway = 10.10.10.1    -> endereço "do roteador" dessa rede
#
# Os IPs dos hosts (10.10.10.11, .12, .13) são atribuídos manualmente no
# bloco abaixo, dentro desta sub-rede.
#
# Nota: o gateway está fixo no código, mas a sub-rede vem de variables.tf.
# Se você mudar `sub_rede`, lembre-se de ajustar também o gateway.
resource "docker_network" "lab" {
  name = "rede_lab"

  ipam_config {
    subnet  = var.sub_rede
    gateway = "10.10.10.1"
  }
}


# 4) Um container por host
#
# `for_each` cria UMA instância de docker_container para CADA item do mapa
# var.hosts (web1, web2 e db1). Isso evita copiar o mesmo bloco três vezes.
#
# Dentro do bloco, `each` tem dois campos:
#   - each.key   -> o nome do item ("web1", "web2", "db1")
#   - each.value -> o objeto desse item ({ ip, porta_ssh, grupo })
#
# Campos do container:
#   - name / hostname: nome do container e nome de rede dentro dele.
#   - image: id da imagem criada no passo 2 (referência implícita -> ordem).
#   - networks_advanced: conecta o container à rede rede_lab com IP fixo.
#       ipv4_address = each.value.ip -> cada host recebe o seu IP.
#   - ports: publica a porta 22 do container (SSH) na sua máquina:
#       internal = 22             -> porta dentro do container
#       external = porta_ssh      -> porta na sua máquina (2201, 2202, 2203)
#       ip = "127.0.0.1"          -> só aceita conexões vindas da própria
#                                    máquina (WSL/host), não da rede local.
#
# Por isso o acesso é feito via 127.0.0.1 e portas diferentes, por exemplo:
#   ssh -p 2201 aluno@127.0.0.1   -> web1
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
#
# Gera o arquivo ../ansible/inventory.ini, que o Ansible usa para saber
# quais hosts existem, em quais grupos estão e como conectar.
#
# - `templatefile()` lê o modelo templates/inventory.tftpl e preenche as
#   partes variáveis com `hosts = var.hosts`. Veja esse arquivo para as
#   diretivas de repetição e condição.
# - Como o inventário sai dos MESMOS dados de var.hosts, não há como ele ficar
#   desatualizado em relação aos containers. Essa é a ideia central de IaC:
#   uma única fonte de verdade.
#
# `depends_on = [docker_container.host]` garante que o inventário só é gerado
# depois dos containers existirem (o template não referencia nenhum atributo
# dos containers, então sem isso a ordem não estaria garantida).
resource "local_file" "inventory" {
  filename = "${path.module}/../ansible/inventory.ini"
  content  = templatefile("${path.module}/templates/inventory.tftpl", { hosts = var.hosts })

  depends_on = [docker_container.host]
}
