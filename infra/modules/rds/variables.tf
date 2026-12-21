variable "identifier" {
  description = "Identificador único da instância RDS (ex.: togglemaster-auth-db)"
  type        = string
}

variable "service_name" {
  description = "Microsserviço dono deste banco (usado em tag)"
  type        = string
}

variable "vpc_id" {
  description = "ID da VPC"
  type        = string
}

variable "private_subnet_ids" {
  description = "Subnets privadas para o subnet group do RDS (mínimo 2 AZs)"
  type        = list(string)
}

variable "allowed_security_group_ids" {
  description = "Security Groups autorizados a conectar na porta 5432 (ex.: SG dos nós do EKS)"
  type        = list(string)
}

variable "db_name" {
  description = "Nome do banco criado na inicialização"
  type        = string
}

variable "username" {
  description = "Usuário administrador do banco"
  type        = string
  default     = "togglemaster"
}

variable "engine_version" {
  description = "Versão major do PostgreSQL"
  type        = string
  default     = "16"
}

variable "instance_class" {
  description = "Classe da instância. db.t3.micro é a mais barata e suficiente para o desafio."
  type        = string
  default     = "db.t3.micro"
}

variable "allocated_storage" {
  description = "Armazenamento inicial (GiB)"
  type        = number
  default     = 20
}

variable "max_allocated_storage" {
  description = "Limite do autoscaling de armazenamento (GiB)"
  type        = number
  default     = 50
}

variable "multi_az" {
  description = "Réplica standby em outra AZ (dobra o custo). Desligado no Academy."
  type        = bool
  default     = false
}

variable "backup_retention_period" {
  description = "Dias de retenção de backup automático (0 = desativado)"
  type        = number
  default     = 0
}
