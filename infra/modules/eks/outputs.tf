output "cluster_name" {
  description = "Nome do cluster"
  value       = aws_eks_cluster.this.name
}

output "cluster_endpoint" {
  description = "Endpoint da API do Kubernetes"
  value       = aws_eks_cluster.this.endpoint
}

output "cluster_certificate_authority" {
  description = "Certificado (base64) da CA do cluster — usado por providers kubernetes/helm"
  value       = aws_eks_cluster.this.certificate_authority[0].data
}

# Security Group criado AUTOMATICAMENTE pelo EKS e associado aos nós do
# Managed Node Group. É ele que liberamos nos SGs do RDS e do ElastiCache.
output "cluster_security_group_id" {
  description = "Security Group do cluster (aplicado aos nós)"
  value       = aws_eks_cluster.this.vpc_config[0].cluster_security_group_id
}

output "node_group_name" {
  description = "Nome do Managed Node Group"
  value       = aws_eks_node_group.this.node_group_name
}
