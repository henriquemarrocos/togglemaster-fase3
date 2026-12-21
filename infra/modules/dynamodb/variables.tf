variable "table_name" {
  description = "Nome da tabela (definido no enunciado: ToggleMasterAnalytics)"
  type        = string
  default     = "ToggleMasterAnalytics"
}

variable "hash_key" {
  description = "Nome do atributo da chave de partição esperado pelo analytics-service"
  type        = string
  default     = "event_id"
}

variable "hash_key_type" {
  description = "Tipo da chave de partição: S, N ou B"
  type        = string
  default     = "S"
}

variable "range_key" {
  description = "Nome da chave de ordenação (opcional, null se não existir)"
  type        = string
  default     = null
}

variable "range_key_type" {
  description = "Tipo da chave de ordenação: S, N ou B"
  type        = string
  default     = "S"
}

variable "point_in_time_recovery" {
  description = "Habilita PITR (backup contínuo)"
  type        = bool
  default     = false
}
