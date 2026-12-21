variable "name" {
  description = "Identificador do cluster Redis (até 40 caracteres, minúsculas e hífen)"
  type        = string
}

variable "vpc_id" {
  description = "ID da VPC"
  type        = string
}

variable "private_subnet_ids" {
  description = "Subnets privadas do subnet group"
  type        = list(string)
}

variable "allowed_security_group_ids" {
  description = "Security Groups autorizados a conectar na porta 6379"
  type        = list(string)
}

variable "node_type" {
  description = "Tipo do nó. cache.t3.micro é o mais barato."
  type        = string
  default     = "cache.t3.micro"
}

variable "engine_version" {
  description = "Versão do Redis"
  type        = string
  default     = "7.1"
}

variable "parameter_group_name" {
  description = "Parameter group compatível com a versão escolhida"
  type        = string
  default     = "default.redis7"
}
