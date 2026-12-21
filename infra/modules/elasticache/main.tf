# =============================================================================
# MÓDULO: ElastiCache for Redis
# =============================================================================
# Cache in-memory do evaluation-service (o "caminho quente" das decisões).
#
# Escolhemos aws_elasticache_cluster com 1 nó (sem réplicas) para manter o
# custo mínimo no Academy. Em produção, o recomendado é aws_elasticache_replication_group
# com réplica em outra AZ, failover automático e criptografia em trânsito (TLS).
#
# Segurança:
#   - Subnets PRIVADAS
#   - Porta 6379 liberada SOMENTE para o SG dos nós do EKS
# =============================================================================

# Subnet group: em quais subnets privadas o Redis pode ser criado
resource "aws_elasticache_subnet_group" "this" {
  name       = "${var.name}-subnets"
  subnet_ids = var.private_subnet_ids

  tags = { Name = "${var.name}-subnets" }
}

# -----------------------------------------------------------------------------
# Security Group do Redis
# -----------------------------------------------------------------------------
resource "aws_security_group" "this" {
  name        = "${var.name}-sg"
  description = "Redis do evaluation-service: acesso apenas a partir dos nos do EKS"
  vpc_id      = var.vpc_id

  tags = { Name = "${var.name}-sg" }
}

resource "aws_vpc_security_group_ingress_rule" "redis" {
  count = length(var.allowed_security_group_ids)

  security_group_id            = aws_security_group.this.id
  referenced_security_group_id = var.allowed_security_group_ids[count.index]
  ip_protocol                  = "tcp"
  from_port                    = 6379
  to_port                      = 6379
  description                  = "Redis a partir dos nos do EKS"
}

resource "aws_vpc_security_group_egress_rule" "all" {
  security_group_id = aws_security_group.this.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
  description       = "Saida liberada"
}

# -----------------------------------------------------------------------------
# Cluster Redis (1 nó)
# -----------------------------------------------------------------------------
resource "aws_elasticache_cluster" "this" {
  cluster_id = var.name

  engine          = "redis"
  engine_version  = var.engine_version
  node_type       = var.node_type
  num_cache_nodes = 1 # Redis em aws_elasticache_cluster aceita apenas 1 nó
  port            = 6379

  # Grupo de parâmetros padrão da AWS para a família da versão
  parameter_group_name = var.parameter_group_name

  subnet_group_name  = aws_elasticache_subnet_group.this.name
  security_group_ids = [aws_security_group.this.id]

  # Snapshots desligados para economizar (0 = sem retenção)
  snapshot_retention_limit = 0

  apply_immediately = true

  tags = {
    Name    = var.name
    Service = "evaluation-service"
  }
}
