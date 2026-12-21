# =============================================================================
# MÓDULO: NETWORKING
# =============================================================================
# Cria a base de rede do ToggleMaster:
#   - 1 VPC
#   - N subnets PÚBLICAS  (uma por AZ) -> Load Balancer do Nginx Ingress e,
#                                         opcionalmente, os nós do EKS
#   - N subnets PRIVADAS  (uma por AZ) -> RDS, ElastiCache e (com NAT) nós do EKS
#   - Internet Gateway + route table pública
#   - NAT Gateway OPCIONAL + route table privada
#
# Por que o NAT é opcional?
#   Nós do EKS em subnets privadas precisam de saída para a internet (puxar
#   imagens, falar com a API do EKS). Isso exige um NAT Gateway, que custa
#   ~US$ 32/mês + tráfego e consome bastante crédito do AWS Academy.
#   Com enable_nat_gateway = false, os nós ficam nas subnets públicas (com IP
#   público), mas continuam protegidos pelos Security Groups.
#   Os BANCOS ficam SEMPRE nas subnets privadas, sem acesso pela internet.
# =============================================================================

# Lista as AZs disponíveis na região (ex.: us-east-1a, us-east-1b, ...)
data "aws_availability_zones" "available" {
  state = "available"

  # No us-east-1 do Academy algumas AZs (ex.: us-east-1e) não suportam EKS.
  # Por isso excluímos AZs configuráveis.
  exclude_names = var.excluded_azs
}

locals {
  # Usa as primeiras "az_count" AZs. EKS exige no mínimo 2 AZs.
  azs = slice(data.aws_availability_zones.available.names, 0, var.az_count)

  # Tag exigida para o Kubernetes/AWS Load Balancer descobrir as subnets do cluster
  cluster_tag = { "kubernetes.io/cluster/${var.cluster_name}" = "shared" }
}

# -----------------------------------------------------------------------------
# VPC
# -----------------------------------------------------------------------------
resource "aws_vpc" "this" {
  cidr_block = var.vpc_cidr

  # Necessários para o EKS e para resolver os endpoints DNS do RDS/ElastiCache
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "${var.name}-vpc" }
}

# -----------------------------------------------------------------------------
# Internet Gateway: porta de saída/entrada da VPC para a internet
# -----------------------------------------------------------------------------
resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = { Name = "${var.name}-igw" }
}

# -----------------------------------------------------------------------------
# Subnets PÚBLICAS
# cidrsubnet("10.0.0.0/16", 8, 0) = 10.0.0.0/24, (…, 8, 1) = 10.0.1.0/24 ...
# -----------------------------------------------------------------------------
resource "aws_subnet" "public" {
  count = var.az_count

  vpc_id            = aws_vpc.this.id
  availability_zone = local.azs[count.index]
  cidr_block        = cidrsubnet(var.vpc_cidr, 8, count.index)

  # Instâncias lançadas aqui recebem IP público automaticamente
  # (obrigatório para os nós do EKS quando NÃO há NAT Gateway).
  map_public_ip_on_launch = true

  tags = merge(local.cluster_tag, {
    Name = "${var.name}-public-${local.azs[count.index]}"
    Tier = "public"
    # Indica que Load Balancers PÚBLICOS (internet-facing) podem ser criados aqui
    "kubernetes.io/role/elb" = "1"
  })
}

# -----------------------------------------------------------------------------
# Subnets PRIVADAS (offset de 100 no CIDR para não colidir com as públicas)
# 10.0.100.0/24, 10.0.101.0/24 ...
# -----------------------------------------------------------------------------
resource "aws_subnet" "private" {
  count = var.az_count

  vpc_id            = aws_vpc.this.id
  availability_zone = local.azs[count.index]
  cidr_block        = cidrsubnet(var.vpc_cidr, 8, count.index + 100)

  tags = merge(local.cluster_tag, {
    Name = "${var.name}-private-${local.azs[count.index]}"
    Tier = "private"
    # Indica que Load Balancers INTERNOS podem ser criados aqui
    "kubernetes.io/role/internal-elb" = "1"
  })
}

# -----------------------------------------------------------------------------
# Route table PÚBLICA: todo tráfego externo (0.0.0.0/0) sai pelo Internet Gateway
# -----------------------------------------------------------------------------
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }

  tags = { Name = "${var.name}-rt-public" }
}

resource "aws_route_table_association" "public" {
  count = var.az_count

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# -----------------------------------------------------------------------------
# NAT Gateway (OPCIONAL) — apenas 1, em uma subnet pública, para economizar.
# Em produção real, usaríamos 1 NAT por AZ para alta disponibilidade.
# -----------------------------------------------------------------------------
resource "aws_eip" "nat" {
  count  = var.enable_nat_gateway ? 1 : 0
  domain = "vpc"

  tags = { Name = "${var.name}-nat-eip" }
}

resource "aws_nat_gateway" "this" {
  count = var.enable_nat_gateway ? 1 : 0

  allocation_id = aws_eip.nat[0].id
  subnet_id     = aws_subnet.public[0].id

  tags = { Name = "${var.name}-nat" }

  # O NAT só funciona depois que o Internet Gateway existe
  depends_on = [aws_internet_gateway.this]
}

# -----------------------------------------------------------------------------
# Route table PRIVADA
# - Com NAT: saída para internet via NAT Gateway (sem entrada pela internet)
# - Sem NAT: apenas tráfego interno da VPC (rota "local", criada automaticamente)
# -----------------------------------------------------------------------------
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.this.id

  # Bloco dinâmico: só cria a rota 0.0.0.0/0 se o NAT estiver habilitado
  dynamic "route" {
    for_each = var.enable_nat_gateway ? [1] : []
    content {
      cidr_block     = "0.0.0.0/0"
      nat_gateway_id = aws_nat_gateway.this[0].id
    }
  }

  tags = { Name = "${var.name}-rt-private" }
}

resource "aws_route_table_association" "private" {
  count = var.az_count

  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private.id
}