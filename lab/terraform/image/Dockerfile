# =============================================================================
# Dockerfile - Imagem de cada "host" do laboratório
#
# Esta imagem é a receita de um computador mínimo Linux: Ubuntu com servidor
# SSH e Python. Cada container criado pelo Terraform (web1, web2, db1) é uma
# cópia dela.
#
# Construída pelo recurso docker_image.host em main.tf, usando esta pasta como
# "contexto de build": só os arquivos daqui são enviados ao Docker. Por isso o
# authorized_keys, gerado pelo Terraform, precisa estar nesta pasta.
#
# Cada instrução roda em ordem e vira uma "camada" da imagem.
# =============================================================================


# Imagem base: Ubuntu 24.04 oficial, publicada no Docker Hub.
# Tudo o que vem depois é instalado EM CIMA dela.
FROM ubuntu:24.04


# Instala os pacotes necessários. Tudo numa única instrução RUN, unida com "\" e "&&":
# isso gera UMA camada só, e a limpeza no final realmente reduz o tamanho.
#
#   apt-get update              atualiza a lista de pacotes disponíveis
#   openssh-server              o sshd: permite conectar via SSH (o alvo do Ansible)
#   python3                     exigido pelo Ansible para executar módulos
#                               nos hosts remotos
#   python3-apt                 permite ao Ansible usar o gerenciador apt
#   sudo                        para o usuário "aluno" ter privilégios de root
#   iproute2                    comando `ip` (ver rotas e interfaces)
#   iputils-ping                comando `ping`
#   curl                        cliente HTTP, útil para testes
#   --no-install-recommends     não instala pacotes "recomendados" extras,
#                               mantendo a imagem pequena
#
#   mkdir -p /run/sshd          o sshd exige esta pasta para iniciar
#   rm -rf /var/lib/apt/lists/* apaga o cache do apt (economiza espaço)
RUN apt-get update \
 && apt-get install -y --no-install-recommends openssh-server python3 python3-apt sudo iproute2 iputils-ping curl \
 && mkdir -p /run/sshd \
 && rm -rf /var/lib/apt/lists/*


# Cria o usuário "aluno", que é quem você usa para entrar via SSH.
#
#   useradd -m -s /bin/bash aluno   cria o usuário, com pasta pessoal (-m)
#                                   e bash como shell (-s)
#   usermod -p '*' aluno            define a senha como "*", um valor que não
#                                   corresponde a nenhuma senha. Assim, login
#                                   por senha fica impossível; só a chave SSH
#                                   funciona.
#   echo "aluno ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/aluno
#                                   permite que "aluno" use sudo SEM senha.
#                                   Necessário para o Ansible administrar o host.
#                                   Em ambiente real isso seria perigoso; aqui é
#                                   só laboratório.
#   mkdir -p ... && chmod 700 ...   cria ~/.ssh com permissão restrita (só o dono).
RUN useradd -m -s /bin/bash aluno \
 && usermod -p '*' aluno \
 && echo "aluno ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/aluno \
 && mkdir -p /home/aluno/.ssh && chmod 700 /home/aluno/.ssh


# Copia a chave pública (gerada no passo 1 do Terraform) para dentro da imagem.
# Quem tiver a chave privada correspondente entra como "aluno" sem senha.
COPY authorized_keys /home/aluno/.ssh/authorized_keys

# Ajusta dono e permissões. O sshd recusa a chave se o arquivo tiver permissão
# muito aberta, então ele precisa ser legível apenas pelo dono (600).
RUN chown -R aluno:aluno /home/aluno/.ssh && chmod 600 /home/aluno/.ssh/authorized_keys


# Documenta que o container usa a porta 22. Não publica nada sozinho: quem
# publica a porta na sua máquina é o `ports` do main.tf.
EXPOSE 22

# Comando executado quando o container inicia. "-D" faz o sshd rodar em
# primeiro plano; sem isso o container terminaria logo depois de começar.
CMD ["/usr/sbin/sshd", "-D"]
