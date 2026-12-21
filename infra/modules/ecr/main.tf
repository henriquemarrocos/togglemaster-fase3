# =============================================================================
# MÓDULO: ECR (Elastic Container Registry)
# =============================================================================
# Cria 1 repositório de imagens Docker para cada microsserviço, via for_each.
# O pipeline de CI (etapa 6) fará push com a tag do commit, ex.:
#   <conta>.dkr.ecr.us-east-1.amazonaws.com/auth-service:v1.0.0-a1b2c3d
# =============================================================================

resource "aws_ecr_repository" "this" {
  for_each = toset(var.repositories)

  name = each.value

  # IMMUTABLE: uma tag, depois de publicada, não pode ser sobrescrita.
  # Combina com o GitOps: cada tag (commit hash) aponta sempre para a mesma imagem,
  # garantindo rastreabilidade e rollback confiável.
  image_tag_mutability = var.image_tag_mutability

  # Scan básico de vulnerabilidades a cada push (complementa o Trivy do pipeline)
  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  # Permite o "terraform destroy" mesmo com imagens dentro (útil no Academy)
  force_delete = var.force_delete

  tags = {
    Name    = each.value
    Service = each.value
  }
}

# Política de ciclo de vida: mantém apenas as N imagens mais recentes.
# Cada commit gera uma imagem nova; sem isso, o armazenamento cresce sem parar.
resource "aws_ecr_lifecycle_policy" "this" {
  for_each = aws_ecr_repository.this

  repository = each.value.name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Mantem apenas as ${var.max_image_count} imagens mais recentes"
        selection = {
          tagStatus   = "any"
          countType   = "imageCountMoreThan"
          countNumber = var.max_image_count
        }
        action = { type = "expire" }
      }
    ]
  })
}
