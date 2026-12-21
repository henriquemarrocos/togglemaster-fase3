output "address" {
  description = "Hostname do nó Redis"
  value       = aws_elasticache_cluster.this.cache_nodes[0].address
}

output "port" {
  description = "Porta do Redis"
  value       = aws_elasticache_cluster.this.port
}

# Formato usado por bibliotecas Go/Python: redis://host:porta
output "redis_url" {
  description = "URL de conexão do Redis (sem TLS)"
  value       = "redis://${aws_elasticache_cluster.this.cache_nodes[0].address}:${aws_elasticache_cluster.this.port}"
}

output "security_group_id" {
  description = "Security Group do Redis"
  value       = aws_security_group.this.id
}
