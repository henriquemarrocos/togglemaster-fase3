# Mapa { "auth-service" = "<conta>.dkr.ecr.us-east-1.amazonaws.com/auth-service", ... }
output "repository_urls" {
  description = "URL de cada repositório ECR, indexada pelo nome do serviço"
  value       = { for name, repo in aws_ecr_repository.this : name => repo.repository_url }
}

output "registry_id" {
  description = "ID do registry (= ID da conta AWS)"
  value       = one(distinct([for repo in aws_ecr_repository.this : repo.registry_id]))
}
