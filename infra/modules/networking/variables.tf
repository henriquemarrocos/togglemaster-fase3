variable "name" {
  description = "Prefixo usado no nome (tag Name) dos recursos de rede"
  type        = string
}

variable "cluster_name" {
  description = "Nome do cluster EKS (usado nas tags kubernetes.io/cluster/<nome>)"
  type        = string
}

variable "vpc_cidr" {
  description = "Bloco CIDR da VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "az_count" {
  description = "Quantidade de AZs (e de subnets públicas/privadas). O EKS exige pelo menos 2."
  type        = number
  default     = 2

  validation {
    condition     = var.az_count >= 2
    error_message = "O EKS exige subnets em pelo menos 2 Availability Zones."
  }
}

variable "excluded_azs" {
  description = "AZs a ignorar. us-east-1e não suporta o control plane do EKS."
  type        = list(string)
  default     = ["us-east-1e"]
}

variable "enable_nat_gateway" {
  description = "Cria um NAT Gateway para as subnets privadas (custo extra). Se false, os nós do EKS ficam nas subnets públicas."
  type        = bool
  default     = false
}
