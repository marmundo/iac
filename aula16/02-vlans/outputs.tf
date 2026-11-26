output "arquivos_gerados" {
  description = "Arquivos de configuração criados"
  value       = [for f in local_file.vlan : f.filename]
}
