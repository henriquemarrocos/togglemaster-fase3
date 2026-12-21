variable "name" {
  description = "Nome da fila principal"
  type        = string
}

variable "visibility_timeout_seconds" {
  description = "Tempo de invisibilidade da mensagem durante o processamento"
  type        = number
  default     = 30
}

variable "message_retention_seconds" {
  description = "Tempo de retenção das mensagens (padrão: 4 dias)"
  type        = number
  default     = 345600
}

variable "max_receive_count" {
  description = "Quantas tentativas antes de enviar a mensagem para a DLQ"
  type        = number
  default     = 5
}
