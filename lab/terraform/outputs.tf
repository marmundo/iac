output "hosts" {
  description = "Nome => endereço SSH a partir do WSL"
  value       = { for nome, h in var.hosts : nome => "ssh -i ~/.ssh/iac_lab -p ${h.porta_ssh} aluno@127.0.0.1" }
}

output "inventario" {
  description = "Arquivo de inventário gerado para o Ansible"
  value       = local_file.inventory.filename
}
