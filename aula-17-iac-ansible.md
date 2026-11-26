---
marp: true
theme: gaia
paginate: true
---

<!-- _class: lead -->
<!-- _paginate: false -->

# Infraestrutura como Código

## Ansible: configuração automatizada

Programação para Redes · Aula 17 · Módulo C
Técnico Subsequente em Redes de Computadores
IFRN Campus Parnamirim · 03/12/2026

---

# Retomada da Aula 16

O Terraform entregou:

- A rede Docker `rede_lab` (`10.10.10.0/24`)
- Três hosts: `web1`, `web2` e `db1`
- O arquivo `ansible/inventory.ini`

Os hosts existem, mas estão **vazios**: sem aplicações, sem usuários, sem padrão.

Hoje: **configurar** o que o Terraform criou.

---

# Plano: 4 blocos de 45 min

| Bloco | Tema | Entrega |
|---|---|---|
| 1 | Ansible e comandos ad hoc | `ping` nos 3 hosts |
| 2 | Playbooks e idempotência | Hosts com ferramentas |
| 3 | Templates, handlers, loops | Servidores web |
| 4 | Roles e integração | Pipeline completo |

---

<!-- _paginate: false -->

![bg fit](img/10-terraform-cria-ansible-configura.png)

---

# Por que Ansible?

- **Sem agente**: usa SSH e Python, que já existem
- **YAML legível**: o playbook é quase um texto
- **Idempotente**: reaplicar não estraga nada
- **Centenas de módulos**: pacotes, arquivos, usuários, serviços, equipamentos de rede

Também gerencia switches e roteadores (módulos `network_cli`).

---

# Script SSH x Ansible

Módulo A: laço em Bash

```bash
# percorre os hosts um a um, sem relatório
for h in web1 web2; do ssh $h "uptime"; done
```

Ansible: um comando

```bash
# -m módulo, -a argumentos; "web" é o grupo do inventário
ansible web -m command -a "uptime"
```

O Ansible cuida de **conexão, paralelismo e relatório**.

---

<!-- _paginate: false -->

![bg fit](img/11-arquitetura-ansible.png)

---

# Instalar o Ansible

```bash
sudo apt update && sudo apt install -y pipx  # gerenciador
pipx ensurepath                # inclui o pipx no PATH
pipx install ansible-core      # instala o Ansible isolado
ansible --version              # confirma a instalação
```

Abra um **novo terminal** após o `ensurepath`.

O `pip` escolhe a versão compatível com o seu Python.

---

# Exercício 1 · 5 min

**Ambiente pronto.**

```bash
ansible --version      # Ansible instalado?
cd ~/iac/lab/terraform && terraform apply  # sobe o laboratório
docker ps              # containers ativos
ls ~/iac/lab/ansible/inventory.ini  # inventário gerado
```

Critério: 3 containers ativos e o inventário existe.

---

<!-- _paginate: false -->

![bg fit](img/12-inventario-grupos.png)

---

# O arquivo `ansible.cfg`

Na pasta `~/iac/lab/ansible`:

```ini
[defaults]
inventory          = inventory.ini  # inventário padrão
host_key_checking  = False   # não pergunta sobre a chave do host
interpreter_python = auto_silent  # detecta o Python do host

[ssh_connection]
pipelining = True            # menos idas e voltas no SSH
ssh_args   = -o UserKnownHostsFile=/dev/null  # sem known_hosts
```

`host_key_checking = False` é aceitável **só no laboratório**.

---

# Primeiro contato: `ping`

```bash
cd ~/iac/lab/ansible   # onde está o ansible.cfg
ansible all -m ping    # "all": todos os hosts do inventário
```

Saída esperada para cada host:

```text
web1 | SUCCESS => {
    "changed": false,
    "ping": "pong"
}
```

`ping` do Ansible testa **SSH + Python**, não o ICMP.

---

# Exercício 2 · 8 min

**Comandos ad hoc.**

```bash
ansible all -m ping                        # SSH + Python ok?
ansible web -m command -a "hostname"       # só o grupo web
ansible db -m command -a "uptime"          # só o grupo db
ansible all -m command -a "ip -br addr" --limit web1  # só web1
```

1. O que `--limit` faz?
2. Qual IP aparece no `web1`?

---

# Módulos essenciais (1/2)

| Módulo | Para quê |
|---|---|
| `ping` | Testar SSH e Python |
| `command` | Executar um comando |
| `apt` | Instalar ou remover pacotes |
| `copy` | Enviar arquivo ou texto |

Prefira **módulos** a `command`/`shell`: eles são idempotentes.

---

# Módulos essenciais (2/2)

| Módulo | Para quê |
|---|---|
| `file` | Criar pastas, ajustar permissões |
| `user` | Criar e gerenciar usuários |
| `service` | Iniciar, parar, recarregar |
| `template` | Gerar arquivos a partir de modelos |

Lista completa: `ansible-doc -l`

---

# Exercício 3 · 8 min

**Facts e idempotência.**

```bash
# setup: coleta os facts; filter mostra só os dados de rede
ansible web1 -m setup -a "filter=ansible_default_ipv4"
# 1ª execução: instala o tree (--become = usar sudo)
ansible all -m apt -a "name=tree state=present" --become
# 2ª execução: já instalado, nada muda
ansible all -m apt -a "name=tree state=present" --become
```

1. Quais dados de rede o `setup` mostra?
2. Compare `CHANGED` e `SUCCESS` nas duas execuções

---

<!-- _paginate: false -->

![bg fit](img/13-anatomia-playbook.png)

---

# Primeiro playbook (1/3)

`01-base.yml`

```yaml
---
- name: Preparar todos os hosts   # nome do play
  hosts: all                      # alvo: todos os hosts
  become: true                    # executa com sudo
  tasks:
    - name: Atualizar o cache do apt
      ansible.builtin.apt:        # módulo apt
        update_cache: true        # equivale a apt update
        cache_valid_time: 3600    # só se passou mais de 1 hora
```

---

# Primeiro playbook (2/3)

```yaml
    - name: Instalar ferramentas de rede
      ansible.builtin.apt:
        name: [iproute2, iputils-ping, curl, net-tools]  # pacotes
        state: present            # garante que estejam instalados

    - name: Criar diretório de relatórios
      ansible.builtin.file:       # módulo file
        path: /opt/relatorios
        state: directory          # garante que a pasta exista
        mode: "0755"              # permissões
```

---

# Primeiro playbook (3/3)

```yaml
    - name: Publicar aviso de acesso (MOTD)
      ansible.builtin.copy:
        dest: /etc/motd           # arquivo no host
        content: |                # texto enviado ao arquivo
          Host gerenciado pelo Ansible.
          Alterações manuais serão sobrescritas.
        mode: "0644"
```

O `|` mantém as quebras de linha do texto.

---

# Executando um playbook

```bash
ansible-playbook 01-base.yml                 # aplica
ansible-playbook 01-base.yml --check --diff  # só simula
ansible-playbook 01-base.yml --limit web1 -v # só o web1, detalhado
```

- `--check`: simula, sem alterar
- `--diff`: mostra o que mudaria nos arquivos
- `-v`: mais detalhes (use `-vvv` para depurar)

---

# Lendo o PLAY RECAP

```text
PLAY RECAP ************************************
db1  : ok=5  changed=2  unreachable=0  failed=0
web1 : ok=5  changed=2  unreachable=0  failed=0
```

- `ok`: tarefas executadas sem erro
- `changed`: tarefas que **alteraram** o host
- `unreachable` e `failed`: investigue primeiro

Valores ilustrativos.

---

<!-- _paginate: false -->

![bg fit](img/14-idempotencia.png)

---

# Exercício 4 · 10 min

**Idempotência na prática.**

1. Execute o `01-base.yml` duas vezes: compare o `changed`
2. Acrescente `tree` à lista de pacotes
3. Rode com `--check --diff` e depois sem
4. Qual task mudou? Quantos hosts?

```bash
# registra o playbook no histórico do Git
git add . && git commit -m "Aula 17: 01-base"
```

---

# Variáveis e facts

`02-fatos.yml`

```yaml
---
- name: Relatório de fatos dos hosts
  hosts: all
  tasks:
    - name: Mostrar identificação do host
      ansible.builtin.debug:   # apenas exibe uma mensagem
        msg: >-                # texto em várias linhas
          {{ inventory_hostname }} tem o IP
          {{ ansible_facts.default_ipv4.address }}
```

Nome: inventário. IP: facts (`gather_facts`).

---

# Exercício 5 · 8 min

**Meu relatório.** Crie `05-relatorio.yml`:

- Para **todos** os hosts
- Uma task `debug` mostrando: nome, IP, sistema operacional e grupos (`{{ group_names }}`)

Dicas: `ansible_facts.distribution`, `ansible_facts.distribution_version`.

Execute e compare a saída de `web1` e `db1`.

---

<!-- _paginate: false -->

![bg fit](img/16-template-jinja2.png)

---

# O modelo `index.html.j2`

```html
<h1>{{ pagina_titulo }}</h1>
<p>Host: <strong>{{ inventory_hostname }}</strong></p>
<p>IP: {{ ansible_facts.default_ipv4.address }}</p>
<p>Sistema: {{ ansible_facts.distribution }}
   {{ ansible_facts.distribution_version }}</p>
```

Trecho do corpo da página, na pasta `templates/`.

Cada host recebe a **sua** versão.

---

# Playbook web (1/3)

`03-web.yml`

```yaml
- name: Configurar servidores web
  hosts: web                  # só o grupo web
  become: true
  vars:                       # variáveis usadas no template
    pagina_titulo: "Laboratório de Redes - IFRN"
  tasks:
    - name: Instalar o nginx
      ansible.builtin.apt:
        name: nginx
        state: present
        update_cache: true
```

---

# Playbook web (2/3)

```yaml
    - name: Publicar a página do host
      ansible.builtin.template:
        src: index.html.j2    # modelo em templates/
        dest: /var/www/html/index.html  # destino no host
        mode: "0644"
      notify: Recarregar o nginx  # aciona o handler se mudou
```

`notify` avisa o **handler**, mas só se o arquivo mudou.

---

<!-- _paginate: false -->

![bg fit](img/15-handlers.png)

---

# Playbook web (3/3)

```yaml
    - name: Garantir nginx em execução
      ansible.builtin.service:
        name: nginx
        state: started        # garante o serviço ligado

  handlers:                   # rodam só quando notificados
    - name: Recarregar o nginx
      ansible.builtin.service:
        name: nginx
        state: reloaded       # recarrega sem derrubar conexões
```

---

# Exercício 6 · 12 min

**Servidores web.**

```bash
ansible-playbook 03-web.yml   # aplica a configuração
ansible web -m command -a "curl -s http://localhost"  # testa
```

Agora altere a página "por fora":

```bash
ansible web1 -b -m shell -a "echo x >> /var/www/html/index.html"
ansible-playbook 03-web.yml   # corrige e dispara o handler
```

O que mudou? O handler rodou?

---

# Loops e condicionais (1/2)

`04-usuarios.yml`

```yaml
  vars:
    usuarios:                 # lista de dados (nome e grupo)
      - { nome: "ana", grupo: "operadores" }
      - { nome: "bruno", grupo: "operadores" }
      - { nome: "carla", grupo: "auditores" }
  tasks:
    - name: Criar os grupos
      ansible.builtin.group:
        name: "{{ item }}"    # item = cada valor do loop
      # extrai os grupos, sem repetição, e percorre um a um
      loop: "{{ usuarios | map(attribute='grupo') | unique | list }}"
```

---

# Loops e condicionais (2/2)

```yaml
    - name: Criar os usuários
      ansible.builtin.user:
        name: "{{ item.nome }}"    # nome do usuário
        groups: "{{ item.grupo }}" # grupo do usuário
      loop: "{{ usuarios }}"       # uma execução por usuário

    - name: Pasta de backups só nos bancos
      ansible.builtin.file:
        path: /var/backups/rede
        state: directory
      # condição: só roda em hosts que pertencem ao grupo db
      when: "'db' in group_names"
```

---

# Exercício 7 · 10 min

**Usuários por dados.**

```bash
ansible-playbook 04-usuarios.yml   # cria grupos e usuários
ansible all -m command -a "getent passwd ana"  # confere o usuário
```

1. Inclua `diego` no grupo `auditores` e reaplique: o que mudou?
2. Em quais hosts a pasta `/var/backups/rede` foi criada? Por quê?

---

<!-- _paginate: false -->

![bg fit](img/17-estrutura-role.png)

---

# Chamando o role

`site.yml`

```yaml
- name: Servidores web
  hosts: web
  become: true
  roles:          # chama os roles, em ordem
    - web         # usa a pasta roles/web/
```

O role `web` reúne as tasks, o handler, o template e as variáveis padrão do nginx.

Esqueleto: `ansible-galaxy init roles/web`

---

# Exercício 8 · 12 min

**Do playbook ao role.**

1. Crie `roles/web/` com `tasks`, `handlers`, `templates` e `defaults`
2. Mova o conteúdo do `03-web.yml` para o role
3. Execute `ansible-playbook site.yml`

Resultado esperado: hosts web com **`changed=0`**, pois já estavam configurados.

Por que o resultado é o mesmo do playbook original?

---

<!-- _paginate: false -->

![bg fit](img/18-pipeline-integrado.png)

---

# Um comando recria tudo

`run.sh`

```bash
#!/usr/bin/env bash
set -euo pipefail   # interrompe no primeiro erro
cd ~/iac/lab/terraform
terraform apply -auto-approve  # cria a infraestrutura
cd ../ansible
ansible-playbook site.yml      # configura os hosts
ansible all -m ping            # verifica a conectividade
```

Para limpar: `terraform destroy` na pasta `terraform`.

---

# Entrega do Módulo C

Repositório Git com:

- `terraform/` e `ansible/` (sem `tfstate` e sem chaves)
- `README.md` com o passo a passo e a topologia
- Evidências: saídas de `plan`, `apply` e `PLAY RECAP`
- Segunda execução do playbook com `changed=0`

---

# Desafio em duplas · 30 min

Integre os **Módulos A, B e C**:

- Script Python com **Paramiko** que lê o `inventory.ini`
- Conecta em cada host da porta indicada
- Executa `curl -s localhost` nos hosts `web`
- Grava um relatório **CSV** com host, status e horário

Mostre o relatório e o `PLAY RECAP`.

---

# Boas práticas com Ansible

- Dê **nomes descritivos** às tasks
- Prefira **módulos** a `command` e `shell`
- Rode `--check` antes de aplicar
- Segredos: **ansible-vault**, nunca em texto puro
- Valide com `ansible-lint` e `--syntax-check`

---

# Recapitulação

Terraform **cria**; Ansible **configura**. Vimos inventário, ad hoc, playbook, idempotência, facts, template, handler, loop, role e a integração.

Checagem rápida:

1. Por que o Ansible não precisa de agente?
2. Quando um handler é executado?
3. O que prova que um playbook é idempotente?

---

# Próximos passos

- **10/12**: integração dos módulos A, B e C (orientação)
- **17/12**: Mostra de Projetos
- Estudo extra: **roteiro em cloud gratuita**
- Repositório atualizado até o dia 10/12

Código completo: pasta `lab-iac/`

---

# Referências

- Documentação: `docs.ansible.com`
- Lista de módulos: `ansible-doc -l`
- MORAES, Gleicon. *Caixa de Ferramentas DevOps*. Casa do Código, 2015.
- CHOI, Brendan. *Introduction to Python Network Automation*. Apress, 2024.
