output "vpc_id" {
  description = "ID da VPC"
  value       = aws_vpc.this.id
}

output "vpc_cidr" {
  description = "CIDR da VPC"
  value       = aws_vpc.this.cidr_block
}

output "public_subnet_ids" {
  description = "IDs das subnets públicas"
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "IDs das subnets privadas"
  value       = aws_subnet.private[*].id
}

# Subnets onde os NÓS do EKS devem rodar:
# privadas se houver NAT (saída para internet garantida), senão públicas.
output "node_subnet_ids" {
  description = "Subnets recomendadas para os nós do EKS, de acordo com enable_nat_gateway"
  value       = var.enable_nat_gateway ? aws_subnet.private[*].id : aws_subnet.public[*].id
}

output "availability_zones" {
  description = "AZs utilizadas"
  value       = local.azs
}
