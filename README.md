# ToggleMaster — Fase 3: Infraestrutura como Código (AWS Academy)

Terraform que provisiona toda a infraestrutura dos 5 microsserviços do ToggleMaster,
substituindo a criação manual da Fase 2. Pensado para as limitações do **AWS Academy**
(nenhuma IAM Role/Policy é criada; tudo usa a `LabRole`).

## Estrutura

```
togglemaster-infra/
├── bootstrap/                # Executado UMA vez: cria o bucket S3 do state remoto
│   ├── main.tf
│   ├── variables.tf
│   └── outputs.tf
└── infra/                    # Projeto principal
    ├── versions.tf           # Versões + backend S3 (configuração parcial)
    ├── backend.hcl.example   # Valores do backend (copiar para backend.hcl)
    ├── providers.tf          # Provider AWS + default_tags
    ├── variables.tf          # Variáveis com defaults para o Academy
    ├── terraform.tfvars.example
    ├── main.tf               # Chamada dos módulos + data source da LabRole
    ├── outputs.tf            # Endpoints, URLs e credenciais (sensíveis)
    └── modules/
        ├── networking/       # VPC, subnets públicas/privadas, IGW, RTs, NAT opcional
        ├── eks/              # aws_eks_cluster + aws_eks_node_group + add-ons
        ├── rds/              # PostgreSQL (reutilizado 3x via for_each)
        ├── elasticache/      # Redis
        ├── dynamodb/         # ToggleMasterAnalytics
        ├── sqs/              # Fila Standard + DLQ
        └── ecr/              # 5 repositórios (for_each)
```

## O que é criado

| Recurso | Quantidade | Observação |
|---|---|---|
| VPC + 2 subnets públicas + 2 privadas | 1 | Tags para o Load Balancer do Ingress |
| Internet Gateway / Route Tables | 1 / 2 | NAT Gateway opcional (`enable_nat_gateway`) |
| EKS cluster + Managed Node Group | 1 | `t3.medium`, min 1 / desired 2 / max 4, **LabRole** |
| RDS PostgreSQL | 3 | auth, flag, targeting — `db.t3.micro`, privados |
| ElastiCache Redis | 1 | `cache.t3.micro`, privado |
| DynamoDB | 1 | `ToggleMasterAnalytics`, on-demand |
| SQS Standard | 1 (+1 DLQ) | evaluation → analytics |
| ECR | 5 | tags imutáveis, scan on push, lifecycle |

Security Groups: RDS (5432) e Redis (6379) aceitam conexões **somente** do Security Group
dos nós do EKS.

## Limitações do AWS Academy e como foram tratadas

- **Sem criação de IAM:** a `LabRole` é lida via `data "aws_iam_role"` e usada em
  `aws_eks_cluster.role_arn` e `aws_eks_node_group.node_role_arn`. Se o data source falhar
  por permissão, informe `lab_role_arn` no `terraform.tfvars`.
- **Módulo público do EKS não utilizado:** `terraform-aws-modules/eks` cria roles, KMS e OIDC
  por padrão; usamos os recursos nativos.
- **RDS Enhanced Monitoring desligado:** exigiria criar uma role.
- **Credenciais temporárias:** expiram a cada sessão do Lab (ver passo 1).
- **Custo:** instâncias pequenas, sem Multi-AZ, sem backups e NAT desligado por padrão.

## Execução (passo 1.5)

### 1. Credenciais do Academy
No Learner Lab: **Start Lab → AWS Details → AWS CLI: Show** e cole em `~/.aws/credentials`:

```ini
[default]
aws_access_key_id=ASIA...
aws_secret_access_key=...
aws_session_token=...
```

Teste com `aws sts get-caller-identity`.

### 2. Bootstrap do backend (somente na primeira vez)
```bash
cd bootstrap
terraform init
terraform apply
terraform output state_bucket_name   # anote o nome do bucket
```

### 3. Configurar o projeto principal
```bash
cd ../infra
cp backend.hcl.example backend.hcl                 # edite "bucket" com o nome anotado
cp terraform.tfvars.example terraform.tfvars       # ajuste se necessário
```

> Antes do apply, confira no console do EKS se a versão em `kubernetes_version` está
> disponível, e confira no código do analytics-service a chave primária da tabela DynamoDB
> (`dynamodb_hash_key`).

### 4. Ciclo do Terraform
```bash
terraform init -backend-config=backend.hcl   # baixa providers e conecta ao state no S3
terraform fmt -recursive                     # formata o código
terraform validate                           # valida sintaxe e referências
terraform plan -out=tfplan                   # mostra o que será criado (grave para o vídeo)
terraform apply tfplan                       # cria os recursos (~15-20 min por causa do EKS/RDS)
```

### 5. Conferir o resultado
```bash
terraform output                                   # endpoints e URLs
terraform output -json rds_credentials             # senhas dos bancos (sensível)
$(terraform output -raw configure_kubectl)         # configura o kubectl
kubectl get nodes                                  # deve listar 2 nós "Ready"
```

### 6. Ao final do dia (economizar créditos)
```bash
terraform destroy
```
O bucket do state (bootstrap) continua existindo, então no próximo Lab basta repetir os
passos 1 e 4.

> ⚠️ Se a conta do Academy for **resetada**, o bucket some junto. Nesse caso, repita
> também o passo 2.
