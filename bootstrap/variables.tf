# Variáveis do bootstrap do backend remoto.

variable "aws_region" {
  description = "Região AWS. O AWS Academy usa us-east-1 por padrão."
  type        = string
  default     = "us-east-1"
}

variable "bucket_prefix" {
  description = "Prefixo do nome do bucket. O ID da conta é concatenado ao final para garantir unicidade global."
  type        = string
  default     = "togglemaster-tfstate"
}

variable "force_destroy" {
  description = "Permite destruir o bucket mesmo com arquivos. Mantido true para facilitar a limpeza no Academy."
  type        = bool
  default     = true
}
