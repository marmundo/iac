# =============================================================================
# versions.tf - Versão do Terraform e dos providers
#
# Fixa quais versões do Terraform e dos plugins (providers) este projeto usa,
# para que o laboratório funcione igual em qualquer máquina.
#
# Provider = plugin que sabe conversar com uma API externa. O Terraform sozinho
# não sabe criar containers nem arquivos; quem faz isso é o provider.
# =============================================================================

terraform {
  # Versão mínima do próprio Terraform. ">= 1.6" aceita 1.6, 1.7, 2.x...
  required_version = ">= 1.6"

  # Providers usados neste projeto. Cada um tem:
  #   - source:  endereço no registro público (registry.terraform.io)
  #   - version: faixa aceitável de versão
  required_providers {
    # Provider "local": cria arquivos no seu computador (usado para
    # authorized_keys e inventory.ini).
    local = { source = "hashicorp/local", version = "~> 2.5" }

    # Provider "docker": conversa com o Docker Engine para criar imagens,
    # redes e containers.
    docker = { source = "kreuzwerker/docker", version = "~> 3.0" }
  }
}

# Configuração do provider docker. Vazia de propósito: ele usa as
# configurações padrão do Docker da sua máquina (o socket local, normalmente
# /var/run/docker.sock). Por isso o Docker precisa estar rodando antes do
# `terraform apply`.
provider "docker" {}

# Sobre o operador "~>" (o "pessimista"):
#   version = "~> 2.5"  significa  >= 2.5 e < 3.0
#   Aceita atualizações menores (2.6, 2.9) mas bloqueia mudanças que podem
#   quebrar (3.0). Por isso é recomendado.
#
# A versão exata que foi instalada fica registrada no arquivo
# .terraform.lock.hcl, gerado pelo `terraform init`.
