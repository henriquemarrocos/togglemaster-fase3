# =============================================================================
# Versões do Terraform/providers e BACKEND REMOTO
# =============================================================================

terraform {
  # use_lockfile (lock do state direto no S3, sem DynamoDB) exige >= 1.10
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.0"
    }
  }

  # ---------------------------------------------------------------------------
  # Backend remoto S3 (requisito do desafio: o state NÃO pode ficar local)
  #
  # Usamos "configuração parcial": os valores ficam no arquivo backend.hcl
  # (copiado de backend.hcl.example). Motivo: blocos "backend" não aceitam
  # variáveis, e o nome do bucket muda a cada conta do Academy.
  #
  #   terraform init -backend-config=backend.hcl
  #
  # Campos esperados no backend.hcl:
  #   bucket       = "togglemaster-tfstate-<ACCOUNT_ID>"
  #   key          = "infra/terraform.tfstate"
  #   region       = "us-east-1"
  #   encrypt      = true
  #   use_lockfile = true   # cria um arquivo .tflock no S3 durante plan/apply
  # ---------------------------------------------------------------------------
  backend "s3" {}
}
