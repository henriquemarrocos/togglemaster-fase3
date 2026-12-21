# =============================================================================
# MÓDULO: SQS
# =============================================================================
# Fila Standard que desacopla os serviços:
#   evaluation-service (PRODUTOR) --> [ fila ] --> analytics-service (CONSUMIDOR)
#
# Também criamos uma DLQ (Dead Letter Queue): mensagens que falharem
# "max_receive_count" vezes são movidas para ela, em vez de travar a fila
# principal ou serem reprocessadas para sempre.
# =============================================================================

# Fila de mensagens "mortas" (falharam várias vezes no processamento)
resource "aws_sqs_queue" "dlq" {
  name = "${var.name}-dlq"

  # Guarda as mensagens com problema por 14 dias (máximo) para investigação
  message_retention_seconds = 1209600

  # Criptografia com chave gerenciada pelo SQS (SSE-SQS, sem custo extra)
  sqs_managed_sse_enabled = true

  tags = { Name = "${var.name}-dlq" }
}

# Fila principal (tipo Standard: alta vazão, entrega "at-least-once")
resource "aws_sqs_queue" "this" {
  name = var.name

  # Tempo que a mensagem fica invisível enquanto um consumidor a processa.
  # Deve ser maior que o tempo de processamento do analytics-service.
  visibility_timeout_seconds = var.visibility_timeout_seconds

  # Quanto tempo uma mensagem não consumida fica na fila (padrão: 4 dias)
  message_retention_seconds = var.message_retention_seconds

  # Long polling: o consumidor espera até 20s por mensagens -> menos requisições vazias
  receive_wait_time_seconds = 20

  sqs_managed_sse_enabled = true

  # Após N falhas de processamento, a mensagem vai para a DLQ
  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.dlq.arn
    maxReceiveCount     = var.max_receive_count
  })

  tags = { Name = var.name }
}

# Restringe quais filas podem usar a DLQ como destino (boa prática)
resource "aws_sqs_queue_redrive_allow_policy" "dlq" {
  queue_url = aws_sqs_queue.dlq.id

  redrive_allow_policy = jsonencode({
    redrivePermission = "byQueue"
    sourceQueueArns   = [aws_sqs_queue.this.arn]
  })
}
