# =============================================================================
# MÓDULO: DynamoDB
# =============================================================================
# Tabela NoSQL onde o analytics-service grava os eventos consumidos da fila SQS.
#
# IMPORTANTE: o nome e a chave primária precisam bater com o que o código do
# analytics-service espera. O enunciado define o nome "ToggleMasterAnalytics";
# confira no código-fonte (Fase 2) o nome/tipo do atributo da chave e ajuste
# as variáveis hash_key / hash_key_type (e range_key, se houver).
# =============================================================================

resource "aws_dynamodb_table" "this" {
  name = var.table_name

  # PAY_PER_REQUEST (on-demand): sem capacidade provisionada, paga por requisição.
  # Ideal para cargas imprevisíveis e para o Academy (custo ~zero sem uso).
  billing_mode = "PAY_PER_REQUEST"

  # Chave de partição (obrigatória)
  hash_key = var.hash_key
  # Chave de ordenação (opcional) — null quando não utilizada
  range_key = var.range_key

  # Só declaramos em "attribute" os atributos que fazem parte de chaves.
  # Os demais campos do evento são livres (schemaless).
  attribute {
    name = var.hash_key
    type = var.hash_key_type # S = string, N = número, B = binário
  }

  dynamic "attribute" {
    for_each = var.range_key == null ? [] : [1]
    content {
      name = var.range_key
      type = var.range_key_type
    }
  }

  # Criptografia em repouso com chave gerenciada pela AWS (sem custo extra)
  server_side_encryption {
    enabled = true
  }

  # Point-in-time recovery: restauração para qualquer segundo dos últimos 35 dias.
  # Desligado por padrão para economizar no Academy.
  point_in_time_recovery {
    enabled = var.point_in_time_recovery
  }

  tags = {
    Name    = var.table_name
    Service = "analytics-service"
  }
}
