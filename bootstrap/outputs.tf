# Use este valor no arquivo infra/backend.hcl (campo "bucket").
output "state_bucket_name" {
  description = "Nome do bucket S3 criado para o state remoto"
  #value       = aws_s3_bucket.tfstate.bucket
  value       = terraform_data.tfstate_bucket.output.bucket
}

output "aws_region" {
  description = "Região onde o bucket foi criado"
  value       = var.aws_region
}
