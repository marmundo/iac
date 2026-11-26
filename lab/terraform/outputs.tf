# =============================================================================
# outputs.tf - Saídas do projeto
#
# Outputs são valores que o Terraform mostra ao final do `apply` (e que podem
# ser consultados depois com `terraform output`). Servem para informar algo
# útil a você ou a outro módulo, sem precisar procurar no código.
# =============================================================================


# Mostra, para cada host, o comando SSH para entrar nele.
#
# O valor é um MAPA gerado por uma expressão `for`, que funciona como um
# "laço" que monta um novo mapa:
#
#   { for nome, h in var.hosts : nome => "..." }
#
#   - percorre var.hosts (web1, web2, db1)
#   - para cada um, `nome` recebe a chave ("web1") e `h` recebe o objeto
#   - a chave do resultado é `nome` e o valor é a string com o comando SSH
#
# A string usa a porta de cada host (h.porta_ssh) e a interpolação
# "${...}", que insere um valor dentro do texto.
#
# Exemplo de saída:
#   web1 = "ssh -i ~/.ssh/iac_lab -p 2201 aluno@127.0.0.1"
output "hosts" {
  description = "Nome => endereço SSH a partir do WSL"
  value       = { for nome, h in var.hosts : nome => "ssh -i ~/.ssh/iac_lab -p ${h.porta_ssh} aluno@127.0.0.1" }
}

# Caminho do arquivo de inventário gerado para o Ansible.
# `local_file.inventory.filename` é o atributo `filename` do recurso criado em
# main.tf; referenciá-lo aqui também cria a dependência de ordem.
output "inventario" {
  description = "Arquivo de inventário gerado para o Ansible"
  value       = local_file.inventory.filename
}
