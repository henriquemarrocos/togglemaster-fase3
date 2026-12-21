# =============================================================================
# TOGGLEMASTER — FASE 3 — INFRAESTRUTURA COMO CÓDIGO (AWS ACADEMY)
# =============================================================================
# Este arquivo "orquestra" os módulos. Cada módulo cuida de uma parte:
#
#   networking  -> VPC, subnets, IGW, route tables, NAT (opcional)
#   eks         -> cluster Kubernetes + node group (usando a LabRole)
#   rds (x3)    -> PostgreSQL de auth, flag e targeting
#   elasticache -> Redis do evaluation-service
#   dynamodb    -> tabela ToggleMasterAnalytics
#   sqs         -> fila evaluation -> analytics (+ DLQ)
#   ecr         -> 5 repositórios de imagem
#
# Ordem de criação: o Terraform calcula sozinho as dependências a partir das
# referências (ex.: o RDS depende do SG do EKS, que depende da VPC).
# =============================================================================

locals {
  name         = "${var.project_name}-${var.environment}" # ex.: togglemaster-dev
  cluster_name = "${local.name}-eks"                      # ex.: togglemaster-dev-eks
}

# -----------------------------------------------------------------------------
# LabRole (AWS ACADEMY) — NÃO criamos roles; apenas LEMOS a existente.
#
# - Se var.lab_role_arn foi informado, usamos ele direto (count = 0 no data).
# - Senão, buscamos a role pelo nome via data source.
# -----------------------------------------------------------------------------
data "aws_iam_role" "lab_role" {
  count = var.lab_role_arn == null ? 1 : 0
  name  = var.lab_role_name
}

locals {
  lab_role_arn = coalesce(var.lab_role_arn, try(data.aws_iam_role.lab_role[0].arn, null))
}

# Dados da conta atual (usados nos outputs, ex.: URL do registry ECR)
data "aws_caller_identity" "current" {}

# =============================================================================
# 1. REDE
# =============================================================================
module "networking" {
  source = "./modules/networking"

  name               = local.name
  cluster_name       = local.cluster_name
  vpc_cidr           = var.vpc_cidr
  az_count           = var.az_count
  enable_nat_gateway = var.enable_nat_gateway
}

# =============================================================================
# 2. CLUSTER EKS
# =============================================================================
module "eks" {
  source = "./modules/eks"

  cluster_name       = local.cluster_name
  kubernetes_version = var.kubernetes_version
  lab_role_arn       = local.lab_role_arn # <- LabRole no cluster E nos nós

  # Control plane enxerga todas as subnets; nós vão para públicas ou privadas
  # dependendo de enable_nat_gateway (ver modules/networking/outputs.tf)
  cluster_subnet_ids  = concat(module.networking.public_subnet_ids, module.networking.private_subnet_ids)
  node_subnet_ids     = module.networking.node_subnet_ids
  public_access_cidrs = var.eks_public_access_cidrs

  node_instance_types = var.node_instance_types
  capacity_type       = var.node_capacity_type
  node_min_size       = var.node_min_size
  node_desired_size   = var.node_desired_size
  node_max_size       = var.node_max_size
}

# =============================================================================
# 3. BANCOS DE DADOS
# =============================================================================

# 3.1 — Três instâncias RDS PostgreSQL (uma por microsserviço) usando for_each.
# Gera: module.rds["auth"], module.rds["flag"], module.rds["targeting"]
module "rds" {
  source   = "./modules/rds"
  for_each = var.rds_databases

  identifier   = "${local.name}-${each.key}-db" # ex.: togglemaster-dev-auth-db
  service_name = each.value.service
  db_name      = each.value.db_name
  username     = each.value.username

  vpc_id             = module.networking.vpc_id
  private_subnet_ids = module.networking.private_subnet_ids

  # Somente os nós do EKS podem conectar na porta 5432
  allowed_security_group_ids = [module.eks.cluster_security_group_id]

  instance_class = var.rds_instance_class
  engine_version = var.rds_engine_version
}

# 3.2 — ElastiCache Redis (evaluation-service)
module "elasticache" {
  source = "./modules/elasticache"

  name               = "${local.name}-redis"
  vpc_id             = module.networking.vpc_id
  private_subnet_ids = module.networking.private_subnet_ids
  node_type          = var.redis_node_type

  # Somente os nós do EKS podem conectar na porta 6379
  allowed_security_group_ids = [module.eks.cluster_security_group_id]
}

# 3.3 — DynamoDB (analytics-service)
# Não fica dentro da VPC: é acessado pela API pública da AWS, autenticado
# pelas credenciais da LabRole dos nós.
module "dynamodb" {
  source = "./modules/dynamodb"

  table_name    = var.dynamodb_table_name
  hash_key      = var.dynamodb_hash_key
  hash_key_type = var.dynamodb_hash_key_type
}

# =============================================================================
# 4. MENSAGERIA
# =============================================================================
module "sqs" {
  source = "./modules/sqs"

  name = var.sqs_queue_name
}

# =============================================================================
# 5. REPOSITÓRIOS DE IMAGEM
# =============================================================================
module "ecr" {
  source = "./modules/ecr"

  repositories = var.ecr_repositories
}
