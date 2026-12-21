# =============================================================================
# MÓDULO: EKS (cluster + Managed Node Group)
# =============================================================================
# ATENÇÃO — AWS ACADEMY:
#   - Este módulo NÃO cria nenhuma IAM Role ou Policy (o Academy bloqueia).
#   - O ARN da LabRole é recebido por variável (var.lab_role_arn) e usado
#     tanto pelo cluster (control plane) quanto pelos nós (node group).
#   - Por isso NÃO usamos o módulo público "terraform-aws-modules/eks":
#     por padrão ele cria roles, policies, chave KMS e provider OIDC (IRSA),
#     o que falharia no Academy. Usamos os recursos "crus" da AWS.
# =============================================================================

# -----------------------------------------------------------------------------
# Control plane do EKS
# -----------------------------------------------------------------------------
resource "aws_eks_cluster" "this" {
  name     = var.cluster_name
  version  = var.kubernetes_version
  role_arn = var.lab_role_arn # <- LabRole (Academy)

  vpc_config {
    # O control plane cria ENIs nessas subnets. Passamos públicas + privadas.
    subnet_ids = var.cluster_subnet_ids

    # Endpoint público: permite rodar kubectl do seu computador e do GitHub Actions.
    endpoint_public_access = true
    # Endpoint privado: os nós falam com a API por dentro da VPC.
    endpoint_private_access = true
    # Restrinja aos seus IPs se quiser mais segurança (ex.: ["203.0.113.10/32"]).
    public_access_cidrs = var.public_access_cidrs
  }

  # Modo de autenticação do cluster.
  # API_AND_CONFIG_MAP: aceita "Access Entries" (novo) e o ConfigMap aws-auth (legado).
  # bootstrap_cluster_creator_admin_permissions = true: quem criou o cluster
  # (a sessão do Academy, voclabs) vira admin automaticamente -> kubectl funciona.
  access_config {
    authentication_mode                         = "API_AND_CONFIG_MAP"
    bootstrap_cluster_creator_admin_permissions = true
  }

  # Logs do control plane no CloudWatch geram custo. Deixamos configurável
  # (padrão: nenhum) para poupar créditos do Academy.
  enabled_cluster_log_types = var.cluster_log_types

  tags = { Name = var.cluster_name }
}

# -----------------------------------------------------------------------------
# Managed Node Group: instâncias EC2 que executam os Pods
# -----------------------------------------------------------------------------
resource "aws_eks_node_group" "this" {
  cluster_name    = aws_eks_cluster.this.name
  node_group_name = "${var.cluster_name}-ng"

  # Os nós HERDAM as permissões desta role. Como é a LabRole, eles conseguem:
  #   - puxar imagens do ECR
  #   - criar Load Balancers (Nginx Ingress)
  #   - acessar SQS e DynamoDB (analytics/evaluation) sem IRSA
  node_role_arn = var.lab_role_arn # <- LabRole (Academy)

  subnet_ids = var.node_subnet_ids

  # AMI otimizada para EKS baseada em Amazon Linux 2023
  ami_type       = "AL2023_x86_64_STANDARD"
  capacity_type  = var.capacity_type # ON_DEMAND ou SPOT
  instance_types = var.node_instance_types
  disk_size      = var.node_disk_size

  # Configuração de Auto Scaling do grupo de nós (igual à Fase 2)
  scaling_config {
    min_size     = var.node_min_size
    desired_size = var.node_desired_size
    max_size     = var.node_max_size
  }

  # Durante atualizações, no máximo 1 nó fica indisponível por vez
  update_config {
    max_unavailable = 1
  }

  labels = {
    workload = "togglemaster"
  }

  # Se o Cluster Autoscaler (ou você, via console) mudar o desired_size,
  # o Terraform NÃO vai "desfazer" a mudança no próximo apply.
  lifecycle {
    ignore_changes = [scaling_config[0].desired_size]
  }

  tags = { Name = "${var.cluster_name}-ng" }
}

# -----------------------------------------------------------------------------
# Add-ons gerenciados do EKS
# Mantêm componentes essenciais do cluster atualizados pela AWS.
# - vpc-cni:    rede dos Pods (cada Pod recebe um IP da VPC)
# - coredns:    DNS interno (ex.: auth-service.auth.svc.cluster.local)
# - kube-proxy: regras de rede dos Services
# Sem service_account_role_arn: o vpc-cni usa as permissões da LabRole do nó.
# -----------------------------------------------------------------------------
resource "aws_eks_addon" "this" {
  for_each = toset(var.cluster_addons)

  cluster_name = aws_eks_cluster.this.name
  addon_name   = each.value

  # Em caso de conflito com a versão instalada por padrão, o add-on gerenciado vence
  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  # O CoreDNS precisa de nós para ficar "Active"
  depends_on = [aws_eks_node_group.this]
}
