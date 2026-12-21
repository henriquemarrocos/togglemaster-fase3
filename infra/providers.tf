# =============================================================================
# Configuração dos providers
# =============================================================================
# As credenciais NÃO ficam no código. O provider AWS lê automaticamente:
#   - ~/.aws/credentials (perfil "default"), ou
#   - variáveis de ambiente AWS_ACCESS_KEY_ID / AWS_SECRET_ACCESS_KEY / AWS_SESSION_TOKEN
#
# No AWS Academy essas credenciais são TEMPORÁRIAS (incluem session token) e
# expiram a cada sessão do Lab. Copie-as novamente de "AWS Details" sempre
# que iniciar o Lab.
# =============================================================================

provider "aws" {
  region = var.aws_region

  # Tags aplicadas a TODOS os recursos. Ajudam a identificar custos no Billing
  # e a filtrar recursos no console.
  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      Phase       = "3"
      ManagedBy   = "Terraform"
    }
  }
}
