# =============================================================================
# BOOTSTRAP DO BACKEND REMOTO (S3)
# =============================================================================
# Problema do "ovo e da galinha": o projeto principal (infra/) guarda o state
# em um bucket S3, mas esse bucket precisa existir ANTES do `terraform init`.
#
# Solução: este mini-projeto separado cria apenas o bucket. Ele é executado
# UMA única vez, com state LOCAL (o arquivo terraform.tfstate fica nesta pasta
# e NÃO deve ser commitado — está no .gitignore).
#
# Uso:
#   cd bootstrap
#   terraform init
#   terraform apply
#   -> anote o output "state_bucket_name" e coloque-o no infra/backend.hcl
# =============================================================================

terraform {
  # use_lockfile (lock nativo no S3) exige Terraform >= 1.10
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  # Tags aplicadas automaticamente em todos os recursos criados por este provider
  default_tags {
    tags = {
      Project   = "ToggleMaster"
      Phase     = "3"
      ManagedBy = "Terraform"
      Component = "tfstate-bootstrap"
    }
  }
}

# Descobre o ID da conta AWS atual (no Academy ele muda a cada novo Lab/conta).
# Usamos o ID no nome do bucket, pois nomes de bucket S3 são GLOBAIS e únicos.
data "aws_caller_identity" "current" {}

#locals {
#  bucket_name = "${var.bucket_prefix}-${data.aws_caller_identity.current.account_id}"
#}

locals {
  bucket_name = "togglemaster-tfstate-${data.aws_caller_identity.current.account_id}"
}

# -----------------------------------------------------------------------------
# Bucket que guardará o terraform.tfstate do projeto principal
# -----------------------------------------------------------------------------
#resource "aws_s3_bucket" "tfstate" {
#  bucket = local.bucket_name
#
  # force_destroy = true permite apagar o bucket mesmo com objetos dentro.
  # Útil no Academy (ambiente de estudo). Em produção, deixe "false".
#  force_destroy = var.force_destroy
#}

# Cria o bucket via AWS CLI (evita o GetObjectLockConfiguration bloqueado pela SCP)
resource "terraform_data" "tfstate_bucket" {
  input = {
    bucket = local.bucket_name
    region = "us-east-1"
  }

  provisioner "local-exec" {
    command = "aws s3api head-bucket --bucket ${self.input.bucket} 2>/dev/null || aws s3api create-bucket --bucket ${self.input.bucket} --region ${self.input.region}"
  }

  provisioner "local-exec" {
    when    = destroy
    command = "aws s3 rb s3://${self.input.bucket} --force"
  }
}

# Versionamento: guarda versões anteriores do state.
# Se um apply corromper o state, é possível restaurar a versão anterior.
resource "aws_s3_bucket_versioning" "tfstate" {
  #bucket = aws_s3_bucket.tfstate.id
  bucket = terraform_data.tfstate_bucket.output.bucket

  versioning_configuration {
    status = "Enabled"
  }
}

# Criptografia em repouso. O state contém dados sensíveis (ex.: senhas do RDS),
# por isso NUNCA deve ficar sem criptografia.
resource "aws_s3_bucket_server_side_encryption_configuration" "tfstate" {
  #bucket = aws_s3_bucket.tfstate.id
  bucket = terraform_data.tfstate_bucket.output.bucket

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256" # SSE-S3 (não exige criar chave KMS)
    }
  }
}

# Bloqueia QUALQUER acesso público ao bucket.
resource "aws_s3_bucket_public_access_block" "tfstate" {
  #bucket = aws_s3_bucket.tfstate.id
  bucket = terraform_data.tfstate_bucket.output.bucket

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
