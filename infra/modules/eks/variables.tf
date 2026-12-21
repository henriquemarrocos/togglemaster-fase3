variable "cluster_name" {
  description = "Nome do cluster EKS"
  type        = string
}

variable "kubernetes_version" {
  description = "Versão do Kubernetes. Confira as versões suportadas no console do EKS antes do apply."
  type        = string
}

variable "lab_role_arn" {
  description = "ARN da IAM Role usada pelo cluster e pelos nós (no Academy: LabRole)"
  type        = string
}

variable "cluster_subnet_ids" {
  description = "Subnets onde o control plane cria suas interfaces (públicas + privadas)"
  type        = list(string)
}

variable "node_subnet_ids" {
  description = "Subnets onde os nós (EC2) serão lançados"
  type        = list(string)
}

variable "public_access_cidrs" {
  description = "CIDRs autorizados a acessar o endpoint público da API do Kubernetes"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "cluster_log_types" {
  description = "Tipos de log do control plane enviados ao CloudWatch (ex.: [\"api\",\"audit\"]). Vazio = sem custo."
  type        = list(string)
  default     = []
}

variable "node_instance_types" {
  description = "Tipos de instância dos nós. t3.medium comporta os 5 microsserviços + Ingress + ArgoCD."
  type        = list(string)
  default     = ["t3.medium"]
}

variable "capacity_type" {
  description = "ON_DEMAND (estável) ou SPOT (mais barato, pode ser interrompido)"
  type        = string
  default     = "ON_DEMAND"

  validation {
    condition     = contains(["ON_DEMAND", "SPOT"], var.capacity_type)
    error_message = "capacity_type deve ser ON_DEMAND ou SPOT."
  }
}

variable "node_disk_size" {
  description = "Tamanho do disco (GiB) de cada nó"
  type        = number
  default     = 20
}

variable "node_min_size" {
  description = "Número mínimo de nós"
  type        = number
  default     = 1
}

variable "node_desired_size" {
  description = "Número desejado de nós"
  type        = number
  default     = 2
}

variable "node_max_size" {
  description = "Número máximo de nós"
  type        = number
  default     = 4
}

variable "cluster_addons" {
  description = "Add-ons gerenciados do EKS a instalar"
  type        = list(string)
  default     = ["vpc-cni", "coredns", "kube-proxy"]
}
