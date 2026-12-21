# =============================================================================
# OUTPUTS — as "strings de conexão" usadas depois nos manifestos Kubernetes
# (ConfigMaps/Secrets) e no pipeline de CI.
#
#   terraform output                         -> lista tudo (sensíveis ocultos)
#   terraform output -json rds_credentials   -> mostra as senhas
#   terraform output -raw configure_kubectl  -> comando para configurar o kubectl
# =============================================================================

# ---------------------------- Conta / IAM ------------------------------------
output "aws_account_id" {
  description = "ID da conta AWS"
  value       = data.aws_caller_identity.current.account_id
}

output "lab_role_arn" {
  description = "Role usada pelo cluster e pelos nós"
  value       = local.lab_role_arn
}

# ---------------------------- Rede -------------------------------------------
output "vpc_id" {
  description = "ID da VPC"
  value       = module.networking.vpc_id
}

output "public_subnet_ids" {
  description = "Subnets públicas"
  value       = module.networking.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Subnets privadas"
  value       = module.networking.private_subnet_ids
}

# ---------------------------- EKS --------------------------------------------
output "eks_cluster_name" {
  description = "Nome do cluster EKS"
  value       = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  description = "Endpoint da API do Kubernetes"
  value       = module.eks.cluster_endpoint
}

output "eks_cluster_security_group_id" {
  description = "Security Group dos nós (liberado no RDS e no Redis)"
  value       = module.eks.cluster_security_group_id
}

output "configure_kubectl" {
  description = "Comando para apontar o kubectl para o novo cluster"
  value       = "aws eks update-kubeconfig --name ${module.eks.cluster_name} --region ${var.aws_region}"
}

# ---------------------------- RDS --------------------------------------------
# Endpoints (não sensíveis): host:porta/banco de cada serviço
output "rds_endpoints" {
  description = "Endpoint de cada banco PostgreSQL"
  value = {
    for key, db in module.rds : key => {
      host     = db.address
      port     = db.port
      database = db.db_name
      username = db.username
    }
  }
}

# Credenciais completas (SENSÍVEL). Serão usadas para criar os Secrets do K8s.
output "rds_credentials" {
  description = "Usuário, senha e URL de conexão de cada banco"
  sensitive   = true
  value = {
    for key, db in module.rds : key => {
      username = db.username
      password = db.password
      # urlencode protege caracteres especiais da senha dentro da URL
      url = "postgresql://${db.username}:${urlencode(db.password)}@${db.address}:${db.port}/${db.db_name}"
    }
  }
}

# ---------------------------- Redis ------------------------------------------
output "redis_endpoint" {
  description = "Host do Redis"
  value       = module.elasticache.address
}

output "redis_url" {
  description = "URL do Redis (redis://host:6379)"
  value       = module.elasticache.redis_url
}

# ---------------------------- DynamoDB ---------------------------------------
output "dynamodb_table_name" {
  description = "Nome da tabela de analytics"
  value       = module.dynamodb.table_name
}

# ---------------------------- SQS --------------------------------------------
output "sqs_queue_url" {
  description = "URL da fila (variável SQS_QUEUE_URL dos serviços)"
  value       = module.sqs.queue_url
}

output "sqs_queue_arn" {
  description = "ARN da fila"
  value       = module.sqs.queue_arn
}

output "sqs_dlq_url" {
  description = "URL da Dead Letter Queue"
  value       = module.sqs.dlq_url
}

# ---------------------------- ECR --------------------------------------------
output "ecr_registry" {
  description = "Endereço do registry (usado no docker login)"
  value       = "${data.aws_caller_identity.current.account_id}.dkr.ecr.${var.aws_region}.amazonaws.com"
}

output "ecr_repository_urls" {
  description = "URL do repositório de cada microsserviço"
  value       = module.ecr.repository_urls
}
