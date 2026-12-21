# =============================================================================
# MÓDULO: RDS PostgreSQL
# =============================================================================
# Módulo REUTILIZÁVEL: o projeto raiz o chama 3 vezes (via for_each):
#   - auth-service
#   - flag-service
#   - targeting-service
# Cada chamada cria uma instância independente, com seu próprio Security Group,
# subnet group e senha aleatória.
#
# Segurança:
#   - Instância em subnet PRIVADA, sem IP público (publicly_accessible = false)
#   - Porta 5432 liberada SOMENTE para o Security Group dos nós do EKS
#   - Disco criptografado
#   - Senha gerada pelo Terraform (random_password), nunca escrita em texto
# =============================================================================

# Senha forte gerada automaticamente.
# Ela fica no state (por isso o state está em S3 criptografado e versionado).
# Caracteres especiais limitados: o RDS não aceita / @ " e espaço.
resource "random_password" "master" {
  length           = 24
  special          = true
  override_special = "!#$%^&*()-_=+[]{}<>:?"
}

# Subnet group: em quais subnets (privadas) o RDS pode ser colocado
resource "aws_db_subnet_group" "this" {
  name       = "${var.identifier}-subnets"
  subnet_ids = var.private_subnet_ids

  tags = { Name = "${var.identifier}-subnets" }
}

# -----------------------------------------------------------------------------
# Security Group do banco
# -----------------------------------------------------------------------------
resource "aws_security_group" "this" {
  name        = "${var.identifier}-sg"
  description = "PostgreSQL de ${var.identifier}: acesso apenas a partir dos nos do EKS"
  vpc_id      = var.vpc_id

  tags = { Name = "${var.identifier}-sg" }
}

# Entrada: porta 5432 APENAS a partir dos SGs informados (nós do EKS)
resource "aws_vpc_security_group_ingress_rule" "postgres" {
  count = length(var.allowed_security_group_ids)

  security_group_id            = aws_security_group.this.id
  referenced_security_group_id = var.allowed_security_group_ids[count.index]
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
  description                  = "PostgreSQL a partir dos nos do EKS"
}

# Saída: liberada (padrão da AWS; o banco só responde às conexões recebidas)
resource "aws_vpc_security_group_egress_rule" "all" {
  security_group_id = aws_security_group.this.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
  description       = "Saida liberada"
}

# -----------------------------------------------------------------------------
# Instância RDS
# -----------------------------------------------------------------------------
resource "aws_db_instance" "this" {
  identifier = var.identifier

  engine         = "postgres"
  engine_version = var.engine_version # versão "major" (ex.: "16"); a AWS escolhe a minor
  instance_class = var.instance_class

  # Armazenamento gp3 com autoscaling até max_allocated_storage
  allocated_storage     = var.allocated_storage
  max_allocated_storage = var.max_allocated_storage
  storage_type          = "gp3"
  storage_encrypted     = true

  db_name  = var.db_name
  username = var.username
  password = random_password.master.result
  port     = 5432

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.this.id]
  publicly_accessible    = false
  multi_az               = var.multi_az

  # --- Ajustes para ambiente de estudo (AWS Academy) ---
  # skip_final_snapshot: permite "terraform destroy" sem gerar snapshot final
  # backup_retention_period = 0: desativa backups automáticos (cria mais rápido)
  # deletion_protection = false: permite destruir o ambiente ao final do dia
  # Em PRODUÇÃO: skip_final_snapshot=false, backup >= 7, deletion_protection=true
  skip_final_snapshot     = true
  backup_retention_period = var.backup_retention_period
  deletion_protection     = false

  # Aplica mudanças imediatamente (e não na próxima janela de manutenção)
  apply_immediately = true

  # Performance Insights e Enhanced Monitoring desligados:
  # o Enhanced Monitoring exige criar uma IAM Role (bloqueado no Academy).
  performance_insights_enabled = false
  monitoring_interval          = 0

  tags = {
    Name    = var.identifier
    Service = var.service_name
  }
}
