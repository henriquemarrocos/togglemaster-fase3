output "address" {
  description = "Hostname do banco (sem porta) — vai para a variável DB_HOST do microsserviço"
  value       = aws_db_instance.this.address
}

output "port" {
  description = "Porta do banco"
  value       = aws_db_instance.this.port
}

output "db_name" {
  description = "Nome do banco"
  value       = aws_db_instance.this.db_name
}

output "username" {
  description = "Usuário administrador"
  value       = aws_db_instance.this.username
}

# sensitive = true: o Terraform não imprime o valor no terminal/logs.
# Para ver: terraform output -json rds_credentials
output "password" {
  description = "Senha do usuário administrador"
  value       = random_password.master.result
  sensitive   = true
}

output "security_group_id" {
  description = "Security Group do banco"
  value       = aws_security_group.this.id
}
