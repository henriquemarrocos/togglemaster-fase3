variable "repositories" {
  description = "Lista de nomes de repositórios (um por microsserviço)"
  type        = list(string)
}

variable "image_tag_mutability" {
  description = "MUTABLE ou IMMUTABLE. IMMUTABLE é recomendado com tags por commit hash."
  type        = string
  default     = "IMMUTABLE"
}

variable "force_delete" {
  description = "Permite apagar o repositório mesmo contendo imagens"
  type        = bool
  default     = true
}

variable "max_image_count" {
  description = "Quantidade máxima de imagens mantidas por repositório"
  type        = number
  default     = 10
}
