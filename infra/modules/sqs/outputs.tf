# A URL é o que os SDKs (boto3 / aws-sdk-go) usam para enviar/receber mensagens
output "queue_url" {
  description = "URL da fila principal"
  value       = aws_sqs_queue.this.url
}

output "queue_arn" {
  description = "ARN da fila principal"
  value       = aws_sqs_queue.this.arn
}

output "queue_name" {
  description = "Nome da fila principal"
  value       = aws_sqs_queue.this.name
}

output "dlq_url" {
  description = "URL da Dead Letter Queue"
  value       = aws_sqs_queue.dlq.url
}
