---
marp: true
theme: gaia
paginate: true
---

<!-- _class: lead -->
<!-- _paginate: false -->

# Infraestrutura como Código

## Fundamentos e Terraform

Programação para Redes · Aula 16 · Módulo C
Técnico Subsequente em Redes de Computadores
IFRN Campus Parnamirim · 26/11/2026

---

# Onde estamos

| Módulo | Foco | Situação |
|---|---|---|
| A | Shell Script e Python | Concluído |
| B | Netmiko, Paramiko, SSH | Concluído |
| **C** | **Infraestrutura como Código** | **Hoje** |
| Final | Projeto Integrador | 17/12 |

Hoje: **Terraform**. Em 03/12: **Ansible**.

---

# Plano: 4 blocos de 45 min

| Bloco | Tema | Entrega |
|---|---|---|
| 1 | Por que IaC? | Terraform instalado |
| 2 | Primeiro manifesto | `init`, `plan`, `apply` |
| 3 | Variáveis e templates | Configs de VLAN |
| 4 | Rede com Docker | 3 hosts + inventário |

Método: prática guiada, exercício curto e commit no Git.

---

# Situação-problema

> O coordenador pede **10 laboratórios de rede idênticos** para amanhã.

Em duplas, 2 minutos:

1. Quanto tempo levaria fazendo à mão?
2. Como garantir que ficaram **iguais**?
3. Como **recriar** um laboratório com defeito?

Resposta moderna: tratar a infraestrutura **como software**.

---

<!-- _paginate: false -->

![bg fit](img/01-manual-vs-iac.png)

---

# Quatro princípios da IaC

| Princípio | Significado |
|---|---|
| **Declarativo** | Descreve o resultado, não os passos |
| **Idempotente** | Reaplicar não duplica nem quebra |
| **Versionado** | O código vive no Git |
| **Reproduzível** | Mesmo código, mesmo ambiente |

Exemplo em redes: "a VLAN 10 **deve existir**" (e não "crie a VLAN 10").

---

# Estilo imperativo

```bash
# Bash: cria a rede do laboratório
docker network create rede_lab
```

Segunda execução:

```text
Error: network with name rede_lab
already exists
```

Você precisa **prever** o estado atual.

---

# Estilo declarativo

```hcl
# Terraform: a rede DEVE existir
resource "docker_network" "lab" {  # tipo + nome local
  name = "rede_lab"                # nome real da rede
}
```

Segunda execução:

```text
No changes. Infrastructure matches
the configuration.
```

A ferramenta **compara** e age só na diferença.

---

# Exercício 1 · 5 min

**Imperativo ou declarativo?** Em duplas:

1. `ip addr add 10.0.0.2/24 dev eth0`
2. `resource "docker_network" "lab"`
3. `for h in web1 web2; do ssh $h reboot; done`
4. "O pacote nginx deve estar presente"

Justifique: diz **como fazer** ou **o que deve existir**?

<!--
Gabarito: 1 imperativo; 2 declarativo; 3 imperativo; 4 declarativo.
-->

---

<!-- _paginate: false -->

![bg fit](img/02-ecossistema-ferramentas.png)

---

# Terraform x Ansible

| | Terraform | Ansible |
|---|---|---|
| Foco | Criar | Configurar |
| Linguagem | HCL | YAML |
| Acesso | API do provider | SSH |
| Guarda estado | Sim (`tfstate`) | Não |

Hoje criamos a infraestrutura. Na próxima aula, configuramos.

---

# Terraform e OpenTofu

- Desde 2023, o Terraform usa a licença **BUSL**
- O **OpenTofu** é um fork aberto, mantido pela Linux Foundation
- A sintaxe (HCL) e o fluxo de trabalho são os mesmos
- Os comandos mudam apenas de nome: `tofu init`, `tofu plan`

Nas aulas usamos o **Terraform**.

---

# Instalar o Terraform (1/2)

Dentro do Ubuntu do WSL (`~`, nunca `/mnt/c`):

```bash
# 1) atualiza o índice e instala as dependências
sudo apt update
sudo apt install -y gnupg curl lsb-release

# 2) baixa a chave pública da HashiCorp e a converte
wget -O - https://apt.releases.hashicorp.com/gpg | \
  sudo gpg --dearmor \
  -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
```

---

# Instalar o Terraform (2/2)

```bash
# 3) registra o repositório (assinado pela chave)
echo "deb [arch=$(dpkg --print-architecture) \
signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] \
https://apt.releases.hashicorp.com $(lsb_release -cs) main" | \
  sudo tee /etc/apt/sources.list.d/hashicorp.list

# 4) instala o Terraform e confere a versão
sudo apt update && sudo apt install -y terraform
terraform -version
```

O repositório APT atende a arquitetura **amd64**.

<!--
Plano B: baixar o binário .zip em developer.hashicorp.com/terraform/install e copiar para /usr/local/bin.
-->

---

# Exercício 2 · 5 min

**Ambiente pronto.** Execute:

```bash
terraform -version    # confirma a instalação
mkdir -p ~/iac/lab && cd ~/iac && git init  # pasta + Git
ssh-keygen -t ed25519 -f ~/.ssh/iac_lab -N ""  # chaves SSH
```

Critério de conclusão:

- `terraform -version` mostra a versão
- Existe `~/.ssh/iac_lab.pub`

---

<!-- _paginate: false -->

![bg fit](img/03-fluxo-terraform.png)

---

<!-- _paginate: false -->

![bg fit](img/04-anatomia-hcl.png)

---

# O que é um provider?

Um **plugin** que ensina o Terraform a conversar com uma plataforma ou serviço.

- O Terraform sozinho **não sabe** criar containers nem VMs
- O provider traduz o seu código HCL em **chamadas de API**
- Cada um oferece seus **recursos** (`resource`) e consultas (`data`)
- Analogia: é como um **driver** de impressora ou placa de rede

<!--
Reforçar: o fluxo init, plan e apply é o mesmo; o que muda de uma plataforma para outra é o provider e os recursos que ele oferece.
-->

---

# Exemplos de providers

| Provider | Gerencia | Exemplo de recurso |
|---|---|---|
| `local` | Arquivos | `local_file` |
| `docker` | Containers e redes | `docker_network` |
| `aws` | Nuvem da Amazon | `aws_instance` |
| `routeros` | Roteadores MikroTik | `routeros_ip_address` |

O **prefixo** do recurso indica o provider.

---

# De onde vêm os providers?

- Catálogo público: `registry.terraform.io`
- Você declara em `required_providers`: **origem** e **versão**
- `terraform init` baixa o plugin para a pasta `.terraform/`
- `.terraform.lock.hcl` registra a **versão exata** usada

A origem segue o formato `autor/nome`: `hashicorp/local`, `kreuzwerker/docker`.

---

# Primeiro manifesto (1/2)

`aula16/01-hello/main.tf`: o provider

```hcl
terraform {
  required_providers {             # plugins que serão usados
    local = {
      source  = "hashicorp/local"  # de onde baixar
      version = "~> 2.5"           # versão compatível
    }
  }
}
```

O provider **local** cria arquivos: sem nuvem e sem custo.

---

# Primeiro manifesto (2/2)

O recurso:

```hcl
resource "local_file" "ola" {         # cria um arquivo local
  filename = "${path.module}/ola.txt" # onde gravar
  content  = "Olá, Infraestrutura como Código!\n"  # conteúdo
}
```

- Tipo: `local_file`; nome local: `ola`
- `path.module` = pasta do manifesto
- Pronto: **9 linhas** descrevem o resultado desejado

---

# Executando

```bash
mkdir -p ~/iac/aula16/01-hello
cd ~/iac/aula16/01-hello
terraform init      # baixa o provider
terraform plan      # mostra o que vai mudar
terraform apply     # confirme com: yes
cat ola.txt            # confere o resultado
```

Acompanhe cada saída: o que o Terraform informou?

---

# Lendo o plan

| Símbolo | Significado |
|---|---|
| `+` | criar |
| `~` | alterar no lugar |
| `-` | destruir |
| `-/+` | destruir e recriar |

`-/+` aparece com **forces replacement**: o item não pode ser alterado no lugar.

---

# Exercício 3 · 8 min

**Alterar e planejar.**

1. Mude uma palavra do `content`
2. `terraform plan`: qual símbolo apareceu?
3. `terraform apply` e confira `ola.txt`
4. `terraform destroy`: e o arquivo?

```bash
# registra o trabalho no histórico do Git
git add . && git commit -m "Aula 16: hello"
```

<!--
Esperado: -/+ porque o conteúdo do local_file exige substituição (forces replacement).
-->

---

<!-- _paginate: false -->

![bg fit](img/05-arquitetura-terraform.png)

---

<!-- _paginate: false -->

![bg fit](img/06-estado-codigo-mundo-real.png)

---

# Exercício 4 · 8 min

**Estado e deriva.** Com o arquivo criado:

```bash
terraform state list  # recursos controlados
terraform show        # detalhes guardados no estado
rm ola.txt            # alteração "por fora"
terraform plan        # o que ele propõe?
terraform apply       # recria o arquivo (corrige o desvio)
```

Por que o `terraform.tfstate` **não** vai para o Git?

---

# Variáveis

```hcl
variable "vlans" {         # entrada: mapa ID -> nome
  type = map(string)       # chave e valor em texto
  default = {              # valor padrão
    "10" = "servidores"
    "20" = "alunos"
    "30" = "visitantes"
  }
}
```

Arquivo `variables.tf`. Tipos: `string`, `number`, `bool`, `list`, `map`, `object`.

---

# `for_each`: um recurso por item

```hcl
resource "local_file" "vlan" {
  for_each = var.vlans   # 1 arquivo por VLAN
  filename = "${path.module}/saida/vlan${each.key}.cfg"
  content = templatefile(  # preenche o modelo
    "${path.module}/templates/vlan.tftpl", {
      id   = each.key      # ID da VLAN
      nome = each.value    # nome da VLAN
  })
}
```

Arquivo `main.tf`. Três VLANs: **três arquivos**, sem repetir código.

---

# `templatefile` (1/2)

O modelo `templates/vlan.tftpl`:

```text
vlan ${id}
 name ${nome}
!
interface vlan ${id}
 description Rede ${nome}
 ip address 192.168.${id}.1 255.255.255.0
```

As lacunas `${...}` recebem os dados do mapa.

---

# `templatefile` (2/2)

O resultado em `saida/vlan10.cfg`:

```text
vlan 10
 name servidores
!
interface vlan 10
 description Rede servidores
 ip address 192.168.10.1 255.255.255.0
```

Dados viram **configuração de equipamento**.

---

# Saídas (`outputs`)

```hcl
output "arquivos_gerados" {  # exibido ao final do apply
  # lista com o caminho de cada arquivo gerado
  value = [for f in local_file.vlan : f.filename]
}
```

```bash
terraform init && terraform apply  # prepara e aplica
terraform output                   # mostra os outputs
```

Saídas alimentam scripts, como os de backup e auditoria do **Módulo B**.

---

# Exercício 5 · 10 min

**Escalando por dados.**

1. Inclua `"40" = "impressoras"` no mapa
2. `terraform plan`: quantos recursos novos?
3. Aplique e abra `saida/vlan40.cfg`
4. Renomeie a VLAN 20 e rode o plan: qual arquivo muda?
5. Extra: `terraform fmt` e `terraform validate`

---

<!-- _paginate: false -->

![bg fit](img/09-organizacao-projeto.png)

---

# Os quatro arquivos do projeto

| Arquivo | Pergunta que responde | Exemplo no lab |
|---|---|---|
| `versions.tf` | Com quais ferramentas? | Terraform >= 1.6, providers `local` e `docker` |
| `variables.tf` | Quais são as entradas? | `chave_publica`, `sub_rede`, `hosts` |
| `main.tf` | O que deve existir? | imagem, rede, containers, inventário |
| `outputs.tf` | O que mostrar no final? | comandos SSH e caminho do inventário |

O Terraform lê **todos os `.tf` da pasta juntos**: separar em arquivos é organização, não regra.

---

# `versions.tf`: ferramentas e versões

```hcl
terraform {
  required_version = ">= 1.6"          # versão mínima do Terraform
  required_providers {
    local  = { source = "hashicorp/local",    version = "~> 2.5" }
    docker = { source = "kreuzwerker/docker", version = "~> 3.0" }
  }
}

provider "docker" {}                   # usa o Docker do WSL
```

- `~> 2.5` aceita 2.5, 2.9… mas bloqueia 3.0
- A versão exata instalada fica em `.terraform.lock.hcl`
- Provider `docker` vazio: usa o socket local, por isso o Docker precisa estar rodando

---

# `variables.tf`: as entradas

```hcl
variable "sub_rede" {
  description = "Sub-rede da rede Docker do laboratório"
  type        = string
  default     = "10.10.10.0/24"
}
```

- `type` recusa valor de outro tipo; `default` vale se nada for informado
- Uso no código: `var.sub_rede`
- Trocar sem editar o arquivo: `terraform apply -var 'sub_rede=10.20.0.0/24'`
- O mapa `hosts` segue o mesmo princípio: uma linha por host

---

# `main.tf`: os recursos

É o único arquivo que descreve **o que deve existir**:

```hcl
resource "docker_network" "lab" {  # TIPO "NOME_LOCAL"
  name = "rede_lab"
}
```

```text
authorized_keys -> imagem -> containers -> inventário
rede ---------------------^
```

- Referência a outro recurso: `docker_network.lab.name`
- Dependência **implícita**: o Terraform deduz pela referência
- Dependência **explícita**: `depends_on`, quando não há referência

---

# `outputs.tf`: as saídas

```hcl
output "hosts" {
  value = { for nome, h in var.hosts :
    nome => "ssh -i ~/.ssh/iac_lab -p ${h.porta_ssh} aluno@127.0.0.1" }
}
```

```text
web1 = "ssh -i ~/.ssh/iac_lab -p 2201 aluno@127.0.0.1"
```

- `terraform output` mostra os valores depois do `apply`
- Scripts (backup, auditoria) leem essas saídas sem abrir o código

---

# Verificação rápida · 5 min

Em duplas, sem reabrir o código:

1. Em qual arquivo fica a sub-rede?
2. Onde a versão do provider `docker` é fixada?
3. Qual arquivo cria os containers?
4. Como ver os comandos SSH sem olhar o código?

<!--
Gabarito: 1 variables.tf; 2 versions.tf; 3 main.tf; 4 terraform output (outputs.tf).
-->

---

<!-- _paginate: false -->

![bg fit](img/08-topologia-lab.png)

---

# Pré-requisitos do Bloco 4

```bash
docker run --rm hello-world  # o Docker funciona?
ls ~/.ssh/iac_lab.pub        # a chave pública existe?
```

Sem Docker no WSL?

- **Docker Desktop** com integração ao WSL, ou
- `sudo apt install -y docker.io` e depois `sudo usermod -aG docker $USER`

Plano B: acompanhe a demonstração.

---

# Imagem do host (1/2)

`lab/terraform/image/Dockerfile`

```dockerfile
FROM ubuntu:24.04
# instala SSH, Python (exigido pelo Ansible) e ferramentas de rede
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
    openssh-server python3 python3-apt sudo \
    iproute2 iputils-ping curl \
 && mkdir -p /run/sshd \
 && rm -rf /var/lib/apt/lists/*
```

Ubuntu + servidor SSH + Python: o que o Ansible exige.

---

# Imagem do host (2/2)

```dockerfile
# cria o usuário aluno, com sudo sem senha
RUN useradd -m -s /bin/bash aluno \
 && usermod -p '*' aluno \
 && echo "aluno ALL=(ALL) NOPASSWD:ALL" \
    > /etc/sudoers.d/aluno \
 && mkdir -p /home/aluno/.ssh \
 && chmod 700 /home/aluno/.ssh
# instala a chave pública e ajusta as permissões
COPY authorized_keys /home/aluno/.ssh/authorized_keys
RUN chown -R aluno:aluno /home/aluno/.ssh \
 && chmod 600 /home/aluno/.ssh/authorized_keys
# mantém o sshd em execução no container
CMD ["/usr/sbin/sshd", "-D"]
```

---

# Providers do laboratório

```hcl
terraform {
  required_providers {   # plugins necessários
    local  = { source = "hashicorp/local", version = "~> 2.5" }
    docker = { source = "kreuzwerker/docker", version = "~> 3.0" }
  }
}

provider "docker" {}  # usa o Docker do WSL
```

Arquivo `versions.tf`: fixa as versões dos providers.

---

# Os hosts como dados

```hcl
default = {
  # nome = { IP fixo, porta SSH no WSL, grupo do Ansible }
  web1 = { ip = "10.10.10.11", porta_ssh = 2201, grupo = "web" }
  web2 = { ip = "10.10.10.12", porta_ssh = 2202, grupo = "web" }
  db1  = { ip = "10.10.10.13", porta_ssh = 2203, grupo = "db" }
}
```

Em `variables.tf`, cada host é um **objeto**: IP, porta SSH e grupo.

---

# A chave SSH

```hcl
# copia sua chave pública para dentro da imagem
resource "local_file" "authorized_keys" {
  filename = "${path.module}/image/authorized_keys"
  content  = file(pathexpand(var.chave_publica))
}
```

Em `main.tf`: copia a sua chave pública para a pasta da imagem. `pathexpand` resolve o `~`.

---

# A imagem do host

```hcl
resource "docker_image" "host" {
  name         = "host-rede:1.0"  # nome da imagem
  keep_locally = true             # mantém após o destroy
  build {                         # constrói do Dockerfile
    context = "${path.module}/image"
    tag     = ["host-rede:1.0"]
  }
  depends_on = [local_file.authorized_keys]  # espera a chave
}
```

`depends_on`: a chave precisa existir **antes** do build.

---

# A rede do laboratório

```hcl
resource "docker_network" "lab" {
  name = "rede_lab"

  ipam_config {                   # endereçamento IP
    subnet  = var.sub_rede        # 10.10.10.0/24
    gateway = "10.10.10.1"        # roteador da rede
  }
}
```

Sub-rede e gateway fixos: endereçamento **previsível**.

---

# Os containers (1/2)

```hcl
resource "docker_container" "host" {
  for_each = var.hosts       # 1 container por host
  name     = each.key
  hostname = each.key
  image    = docker_image.host.image_id  # imagem criada

  networks_advanced {        # conecta à rede_lab
    name         = docker_network.lab.name
    ipv4_address = each.value.ip  # IP fixo
  }
```

---

# Os containers (2/2)

```hcl
  ports {                    # publica a porta no WSL
    internal = 22            # SSH dentro do container
    external = each.value.porta_ssh  # porta no WSL
    ip       = "127.0.0.1"   # acesso só local
  }
}
```

A porta 22 do container fica em `127.0.0.1:2201`, `2202`, `2203`. Só o seu computador acessa.

---

# O inventário do Ansible

```hcl
# gera o inventário do Ansible a partir do mapa de hosts
resource "local_file" "inventory" {
  filename = "${path.module}/../ansible/inventory.ini"
  content  = templatefile(
    "${path.module}/templates/inventory.tftpl",
    { hosts = var.hosts })
  depends_on = [docker_container.host]  # após os hosts
}
```

O Terraform escreve o arquivo que o Ansible vai ler na próxima aula.

---

# Inventário gerado

`ansible/inventory.ini`

```ini
# [grupo] e, em cada host: endereço e porta SSH
[web]
web1 ansible_host=127.0.0.1 ansible_port=2201
web2 ansible_host=127.0.0.1 ansible_port=2202

[db]
db1 ansible_host=127.0.0.1 ansible_port=2203
```

Mesmos dados, dois destinos: **containers** e **inventário**.

---

# Exercício 6 · 15 min

**Subindo o laboratório.**

```bash
cd ~/iac/lab/terraform
terraform init && terraform plan  # prepara e simula
terraform apply  # cria rede, imagem e containers
```

O plan deve indicar **7 recursos a criar**.

Mostre ao professor o resultado de `docker ps`.

---

# Exercício 6 · verificação

```bash
ssh -i ~/.ssh/iac_lab -p 2201 aluno@127.0.0.1 hostname  # SSH
docker exec web1 ping -c 2 10.10.10.12  # web1 -> web2
cat ../ansible/inventory.ini            # inventário gerado
```

Responda:

1. O `hostname` mostrou qual nome?
2. O `web1` alcança o `web2` pela rede Docker?
3. O inventário lista os três hosts?

---

# Exercício 7 · 10 min

**Escalar a rede.** Acrescente em `variables.tf`:

```hcl
# novo host: basta declarar no mapa e aplicar
web3 = { ip = "10.10.10.14", porta_ssh = 2204, grupo = "web" }
```

1. `terraform plan`: o que será criado? E recriado?
2. Aplique e veja o novo `inventory.ini`
3. Remova o `web3` e aplique: o que foi destruído?

<!--
Esperado: novo container + inventory.ini recriado (conteúdo mudou). Remover web3 destrói só o web3.
-->

---

# Boas práticas

- **Versione** `*.tf`, `templates/` e `.terraform.lock.hcl`
- **Nunca** versione `*.tfstate`, `.terraform/` e chaves
- Fixe a versão dos providers (`~> 3.0`)
- Rode `terraform fmt` e `terraform validate`
- **Leia o plan** antes de aplicar

---

# Registro no Git

```bash
cd ~/iac
git add .       # inclui os arquivos (sem tfstate)
git commit -m "Aula 16: Terraform e laboratório Docker"
git log --oneline   # histórico de versões
```

Confirme que `.gitignore` exclui `*.tfstate` e `.terraform/`.

O estado e as chaves **não** vão para o repositório.

---

# Recapitulação

Hoje vimos: IaC, declarativo x imperativo, fluxo `init`, `plan`, `apply`, `destroy`, estado, variáveis, `for_each`, `templatefile`, dependências e um laboratório de rede.

Checagem rápida:

1. Para que serve o `plan`?
2. Por que proteger o `tfstate`?
3. O que significa `-/+`?

---

# Para a próxima aula

- Mantenha o laboratório funcionando (`terraform apply`)
- Leve o `lab/terraform` versionado no Git
- Em **03/12**: Ansible configura `web1`, `web2` e `db1`
- Estudo extra: **roteiro de estudo em cloud gratuita**

Código completo: pasta `lab-iac/`

---

# Referências

- Documentação: `developer.hashicorp.com/terraform`
- Provider Docker: `registry.terraform.io/providers/kreuzwerker/docker`
- Provider Local: `registry.terraform.io/providers/hashicorp/local`
- MORAES, Gleicon. *Caixa de Ferramentas DevOps*. Casa do Código, 2015.
