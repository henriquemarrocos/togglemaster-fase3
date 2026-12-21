# =============================================================================
# Variáveis do projeto raiz
# Valores padrão já pensados para o AWS Academy. Para sobrescrever, crie um
# terraform.tfvars a partir de terraform.tfvars.example.
# =============================================================================

# ---------------------------- Geral ------------------------------------------
variable "aws_region" {
  description = "Região AWS (Academy: us-east-1)"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Nome do projeto, usado como prefixo dos recursos"
  type        = string
  default     = "togglemaster"
}

variable "environment" {
  description = "Nome do ambiente (ex.: dev, hml, prod)"
  type        = string
  default     = "dev"
}

# ---------------------------- IAM (Academy) ----------------------------------
variable "lab_role_name" {
  description = "Nome da role existente no Academy usada pelo EKS e pelos nós"
  type        = string
  default     = "LabRole"
}

variable "lab_role_arn" {
  description = <<-EOT
    ARN da LabRole informado manualmente (opcional).
    Use SOMENTE se o data source "aws_iam_role" falhar por falta de permissão
    (iam:GetRole). Formato: arn:aws:iam::<ACCOUNT_ID>:role/LabRole
  EOT
  type        = string
  default     = null
}

# ---------------------------- Rede -------------------------------------------
variable "vpc_cidr" {
  description = "CIDR da VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "az_count" {
  description = "Quantidade de AZs utilizadas (mínimo 2 para o EKS)"
  type        = number
  default     = 2
}

variable "enable_nat_gateway" {
  description = "true = nós do EKS em subnets privadas com NAT (custo extra). false = nós em subnets públicas."
  type        = bool
  default     = false
}

# ---------------------------- EKS --------------------------------------------
variable "kubernetes_version" {
  description = "Versão do Kubernetes do EKS. Verifique as versões em suporte padrão antes do apply."
  type        = string
  default     = "1.35"
}

variable "eks_public_access_cidrs" {
  description = "CIDRs que podem acessar a API do cluster. 0.0.0.0/0 é necessário para o GitHub Actions (IPs dinâmicos)."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "node_instance_types" {
  description = "Tipos de instância dos nós"
  type        = list(string)
  default     = ["t3.medium"]
}

variable "node_capacity_type" {
  description = "ON_DEMAND ou SPOT"
  type        = string
  default     = "ON_DEMAND"
}

variable "node_min_size" {
  description = "Mínimo de nós"
  type        = number
  default     = 1
}

variable "node_desired_size" {
  description = "Quantidade desejada de nós"
  type        = number
  default     = 2
}

variable "node_max_size" {
  description = "Máximo de nós"
  type        = number
  default     = 4
}

# ---------------------------- Bancos relacionais ------------------------------
variable "rds_instance_class" {
  description = "Classe das 3 instâncias RDS"
  type        = string
  default     = "db.t3.micro"
}

variable "rds_engine_version" {
  description = "Versão major do PostgreSQL"
  type        = string
  default     = "16"
}

# Um item por microsserviço que usa PostgreSQL.
# A chave do mapa vira parte do identificador do RDS (togglemaster-<chave>-db).
# Ajuste db_name/username conforme o que cada serviço espera nas variáveis de ambiente.
variable "rds_databases" {
  description = "Bancos PostgreSQL a criar (um RDS por microsserviço)"
  type = map(object({
    service  = string
    db_name  = string
    username = string
  }))
  default = {
    auth = {
      service  = "auth-service"
      db_name  = "auth_db"
      username = "auth_user"
    }
    flag = {
      service  = "flag-service"
      db_name  = "flag_db"
      username = "flag_user"
    }
    targeting = {
      service  = "targeting-service"
      db_name  = "targeting_db"
      username = "targeting_user"
    }
  }
}

# ---------------------------- Redis ------------------------------------------
variable "redis_node_type" {
  description = "Tipo do nó ElastiCache"
  type        = string
  default     = "cache.t3.micro"
}

# ---------------------------- DynamoDB ---------------------------------------
variable "dynamodb_table_name" {
  description = "Nome da tabela de analytics"
  type        = string
  default     = "ToggleMasterAnalytics"
}

variable "dynamodb_hash_key" {
  description = "Chave de partição esperada pelo analytics-service (confira no código)"
  type        = string
  default     = "event_id"
}

variable "dynamodb_hash_key_type" {
  description = "Tipo da chave de partição (S, N ou B)"
  type        = string
  default     = "S"
}

# ---------------------------- SQS --------------------------------------------
variable "sqs_queue_name" {
  description = "Nome da fila de eventos (evaluation -> analytics)"
  type        = string
  default     = "togglemaster-evaluation-events"
}

# ---------------------------- ECR --------------------------------------------
variable "ecr_repositories" {
  description = "Repositórios ECR (um por microsserviço)"
  type        = list(string)
  default = [
    "auth-service",
    "flag-service",
    "targeting-service",
    "evaluation-service",
    "analytics-service",
  ]
}
