# Design de Arquitetura — Moodle Docker AWS Challenge

---

## Visão Geral

Esta solução implanta o Moodle 4.x em uma instância EC2 (`t3.medium`) rodando Docker na região `us-east-1` da AWS, conectada a um banco de dados gerenciado RDS PostgreSQL 15 (`db.t3.micro`) em subnet privada. Toda a infraestrutura é provisionada via Terraform, organizada em três módulos independentes: `networking`, `compute` e `database`.

O ambiente Docker local (`docker compose up -d`) serve como referência de desenvolvimento e validação. O deploy na AWS replica a mesma stack — Moodle + PostgreSQL — com a diferença de que o banco é gerenciado pelo RDS em vez de um contêiner, garantindo durabilidade e backups automáticos sem gestão manual do processo de banco.

O acesso externo ao Moodle é feito pela porta 80 do DNS público da EC2. O uso de HTTPS não é possível no AWS Learn Lab (ACM e CloudFront são bloqueados), de modo que o DNS público da instância substitui o Route 53 e o Moodle é servido em HTTP para fins educacionais. As credenciais são gerenciadas exclusivamente via `terraform.tfvars` (não commitado) e variáveis marcadas como `sensitive = true`.

A restrição mais relevante do ambiente AWS Learn Lab é a proibição de criar recursos IAM. O acesso da EC2 aos serviços AWS é provisionado por meio do `LabInstanceProfile` pré-existente, referenciado como `data source` no módulo `compute` — nunca como `resource`.

---

## Diagrama de Arquitetura

```mermaid
graph TD
    INTERNET["🌐 Internet"]

    subgraph VPC["VPC — 10.0.0.0/16  (us-east-1)"]
        IGW["Internet Gateway"]
        RT["Route Table Pública\n0.0.0.0/0 → IGW"]

        subgraph PublicSubnet["Subnet Pública — 10.0.1.0/24  (us-east-1a)"]
            SG_EC2["Security Group EC2\nIngresso: TCP 80 (0.0.0.0/0)\nIngresso: TCP 22 (IP restrito)\nEgresso: tudo liberado"]
            EC2["EC2 t3.medium\nAmazon Linux 2023\nDocker + Moodle 4.x\nPorta 80"]
        end

        subgraph PrivateSubnet1["Subnet Privada A — 10.0.2.0/24  (us-east-1a)"]
            RDS["RDS PostgreSQL 15\ndb.t3.micro · 20 GB gp2\npublicly_accessible = false"]
            SG_RDS["Security Group RDS\nIngresso: TCP 5432\n← origem: SG EC2"]
        end

        PrivateSubnet2["Subnet Privada B — 10.0.3.0/24  (us-east-1b)\n(membro do subnet group)"]
    end

    DBGROUP["RDS DB Subnet Group\nprivate-a (us-east-1a) + private-b (us-east-1b)"]
    LABROLE["LabInstanceProfile\n(IAM Instance Profile\nvia data source)"]

    INTERNET -->|"HTTP :80"| IGW
    IGW --> RT
    RT --> EC2
    EC2 -->|"PostgreSQL :5432"| RDS
    DBGROUP -.-> PrivateSubnet1
    DBGROUP -.-> PrivateSubnet2
    EC2 -.->|"assume profile"| LABROLE
```

> **Nota 1:** o `aws_db_subnet_group` é um recurso lógico que referencia as duas subnets privadas — ele não "roda" dentro de uma subnet. A subnet privada B (`us-east-1b`) existe apenas para satisfazer a exigência de ao menos 2 AZs distintas; não há instância RDS ativa nela.
>
> **Nota 2:** não há NAT Gateway. A EC2 fica na subnet pública (acesso direto via IGW) e nada nas subnets privadas inicia tráfego de saída, portanto um NAT seria custo sem função.
>
> **Nota 3:** o contêiner Moodle (imagem `bitnami/moodle:4`) escuta internamente na porta **8080**; o `docker-compose.yml` gerado pelo `user_data.sh` mapeia `80:8080`, de modo que o tráfego externo chega na porta 80 e é encaminhado ao contêiner.

---

## Decisões de Design

| Componente | Escolha | Justificativa |
|---|---|---|
| Tipo de instância EC2 | `t3.medium` | 2 vCPUs e 4 GB RAM atendem o mínimo recomendado pelo Moodle para carga educacional; o tipo `t3` está disponível no AWS Learn Lab e tem custo moderado no On-Demand. |
| Engine do banco de dados | RDS PostgreSQL 15 | Mantém paridade com o ambiente Docker local (`postgres:15`), eliminando diferenças de comportamento entre desenvolvimento e produção. O PostgreSQL é o banco recomendado pelo Moodle para deploys em produção. |
| Classe da instância RDS | `db.t3.micro` | Menor classe disponível no Learn Lab, suficiente para a carga de um ambiente educacional com poucos usuários simultâneos. Minimiza o consumo de créditos do Lab. |
| AMI da EC2 | Amazon Linux 2023 | AMI oficialmente mantida pela AWS, com suporte nativo a Docker via `dnf` e atualizações de segurança frequentes. Compatível com o `user_data.sh` do template. |
| Topologia de rede | 1 subnet pública + 2 privadas | A EC2 precisa de IP público para acesso HTTP/SSH; o RDS deve estar em subnet privada (sem acesso direto à internet). Duas AZs privadas são obrigatórias para o `aws_db_subnet_group`. |
| Acesso IAM na EC2 | `LabInstanceProfile` via `data source` | O AWS Learn Lab proíbe a criação de `aws_iam_role`, `aws_iam_instance_profile` e `aws_iam_user`. O `LabInstanceProfile` pré-provisionado pelo Lab é referenciado como `data "aws_iam_instance_profile"`. |
| Sem HTTPS | HTTP porta 80 | ACM e CloudFront são bloqueados no AWS Learn Lab. Para fins educacionais, o DNS público da EC2 com HTTP é suficiente. |
| Backend Terraform | Local (padrão) | Adequado para uso individual no Learn Lab. Para equipe, o alvo seria S3 + DynamoDB para lock de estado, mas o próprio Learn Lab bloqueia a criação de tabelas DynamoDB — por isso o estado local é a escolha viável no Lab. |

---

## Componentes

### VPC

A VPC `moodle-challenge-vpc` cobre o bloco CIDR `10.0.0.0/16` na região `us-east-1`, com `enable_dns_support = true` e `enable_dns_hostnames = true`. Os nomes DNS internos são necessários para que o endpoint do RDS seja resolvível pela EC2 dentro da VPC.

### Subnets

| Nome | Tipo | CIDR | AZ | Recurso hospedado |
|---|---|---|---|---|
| `moodle-challenge-public` | Pública | `10.0.1.0/24` | `us-east-1a` | EC2 (Moodle) |
| `moodle-challenge-private-a` | Privada | `10.0.2.0/24` | `us-east-1a` | RDS PostgreSQL (instância ativa) |
| `moodle-challenge-private-b` | Privada | `10.0.3.0/24` | `us-east-1b` | — (membro do `aws_db_subnet_group`; sem instância ativa) |

A subnet pública tem `map_public_ip_on_launch = true`, de modo que a EC2 recebe um IP público automaticamente sem necessidade de Elastic IP.

### Internet Gateway e Route Table

O Internet Gateway `moodle-challenge-igw` é associado à VPC e é a única rota de saída para a internet. A Route Table pública `moodle-challenge-rt-public` contém a rota `0.0.0.0/0 → IGW` e está associada exclusivamente à subnet pública. As subnets privadas não possuem rota para a internet (sem NAT Gateway), o que isola o RDS de acesso externo.

### Security Group — EC2

**Nome:** `moodle-challenge-sg-ec2`

| Direção | Protocolo | Porta | Origem/Destino | Propósito |
|---|---|---|---|---|
| Ingresso | TCP | 80 | `0.0.0.0/0` | Acesso HTTP ao Moodle |
| Ingresso | TCP | 22 | `var.ssh_allowed_cidr` | SSH restrito ao CIDR configurado em `terraform.tfvars` |

> **Atenção:** o default de `ssh_allowed_cidr` em `variables.tf` é `0.0.0.0/0` (marcado com `TODO`). Antes do apply, defina seu IP no `terraform.tfvars` (`ssh_allowed_cidr = "SEU_IP/32"`, obtido com `curl -s ifconfig.me`). Sem isso, o SSH fica aberto para a internet.
| Egresso | Todos | Todos | `0.0.0.0/0` | Download de imagens Docker e atualizações |

### Security Group — RDS

**Nome:** `moodle-challenge-sg-rds`

| Direção | Protocolo | Porta | Origem | Propósito |
|---|---|---|---|---|
| Ingresso | TCP | 5432 | SG da EC2 (`security_groups`) | PostgreSQL acessível somente pela EC2 |
| Egresso | Todos | Todos | `0.0.0.0/0` | Padrão permissivo (RDS não inicia conexões externas) |

A regra de ingresso usa `security_groups = [aws_security_group.ec2.id]` — nunca `cidr_blocks`. Isso garante que somente instâncias com o SG da EC2 consigam conectar na porta 5432.

### Instância EC2

| Atributo | Valor |
|---|---|
| Tipo | `t3.medium` |
| AMI | Amazon Linux 2023 (data source `aws_ami`, `most_recent = true`) |
| Subnet | `moodle-challenge-public` (us-east-1a) |
| IP público | Atribuído automaticamente pela subnet |
| Key pair | `moodle-key` (criado via `aws_key_pair` com chave pública local) |
| IAM profile | `LabInstanceProfile` (referenciado via `data "aws_iam_instance_profile"`) |
| Volume raiz | 20 GB gp3 |
| `user_data` | `templatefile("user_data.sh", {...})` — instala Docker 24+, Docker Compose v2, gera `.env` e `docker-compose.yml` em `/opt/moodle` e executa `docker compose up -d` no primeiro boot |

O `docker-compose.yml` gerado na instância usa a imagem pública `bitnami/moodle:4` (contêiner escuta na porta 8080) com o mapeamento `80:8080` — o tráfego externo chega na porta 80 do host e é encaminhado ao contêiner. As variáveis de conexão ao RDS (`MOODLE_DATABASE_HOST`, porta, nome, usuário e senha) são injetadas via `templatefile()` e gravadas no `.env` (permissões restritas, não versionado).

### RDS PostgreSQL

| Atributo | Valor |
|---|---|
| Engine | PostgreSQL 15 |
| Classe | `db.t3.micro` |
| Armazenamento | 20 GB gp2 |
| Multi-AZ | Não (custo do Learn Lab) |
| `publicly_accessible` | `false` |
| Subnet group | Cobre `private-a` (us-east-1a) e `private-b` (us-east-1b) |
| Backup | `backup_retention_period = 0` (desabilitado no Learn Lab) |
| `skip_final_snapshot` | `true` (evita snapshot ao destruir) |

---

## Segurança

**Isolamento de rede:** o RDS está em subnets privadas sem rota para a internet. Mesmo que a senha do banco fosse exposta, não seria possível conectar ao RDS de fora da VPC.

**Princípio do menor privilégio nos Security Groups:** a porta 5432 do RDS aceita tráfego exclusivamente do Security Group da EC2 (referência por ID de SG, não por CIDR). A porta 22 da EC2 é restrita ao CIDR definido em `ssh_allowed_cidr` — deve ser o IP do operador (`curl ifconfig.me/ip`), nunca `0.0.0.0/0` em produção.

**Gerenciamento de credenciais:** `db_password` e `moodle_admin_pass` são declaradas com `sensitive = true` no Terraform, o que impede que seus valores apareçam nos logs do `plan`/`apply`. Os valores reais ficam em `terraform.tfvars`, que está coberto pelo `.gitignore` e nunca deve ser commitado. O arquivo `docker/.env` segue a mesma proteção.

**IAM sem elevação de privilégios:** nenhum `resource "aws_iam_role"` ou `resource "aws_iam_user"` é criado. O `LabInstanceProfile` pré-existente é apenas referenciado via `data source`, sem conceder permissões adicionais.

**Estado do Terraform:** o arquivo `terraform.tfstate` está coberto pelo `.gitignore`. Ele pode conter valores sensíveis em texto claro — em produção, o estado deve ser armazenado em backend S3 com criptografia e acesso restrito.

---

## Escalabilidade

**Limitações atuais do Learn Lab:**
- EC2 single-instance: sem Auto Scaling Group nem Load Balancer.
- RDS single-AZ: sem Multi-AZ, logo sem failover automático.
- Sem HTTPS: impossível com as restrições do Learn Lab (sem ACM/CloudFront).
- Credenciais temporárias (~4h): inviabiliza automação contínua sem rotação.

**Para escalar em produção:**

| Melhoria | Mudança no Terraform |
|---|---|
| Alta disponibilidade da aplicação | Substituir `aws_instance` por `aws_autoscaling_group` + `aws_lb` |
| Banco resiliente | Adicionar `multi_az = true` e `backup_retention_period = 7` no `aws_db_instance` |
| HTTPS | Adicionar `aws_acm_certificate` + `aws_lb_listener` na porta 443 |
| Cache de sessões | Adicionar `aws_elasticache_cluster` (Redis) e configurar o Moodle para usá-lo |
| Estado remoto | Adicionar `backend "s3"` em `versions.tf` com bucket S3 + DynamoDB para lock |
| DNS gerenciado | Adicionar `aws_route53_record` apontando para o Load Balancer |

Essas mudanças são modulares: cada uma pode ser adicionada ao Terraform existente sem reestruturar os módulos `networking`, `compute` e `database`.

---

## Custo Estimado

Estimativa para uso contínuo (730 h/mês) na região `us-east-1`, preços On-Demand de dezembro de 2024:

| Serviço | Tipo/Configuração | Custo estimado (USD/mês) |
|---|---|---|
| EC2 | `t3.medium`, On-Demand, 730h | ~$30,37 |
| RDS PostgreSQL | `db.t3.micro`, 20 GB gp2, 730h | ~$15,33 |
| Armazenamento EBS (EC2) | 20 GB gp3 | ~$1,60 |
| Transferência de dados | ~10 GB saída/mês | ~$0,90 |
| **Total estimado** | | **~$48,20** |

> Referência: [AWS Pricing Calculator](https://calculator.aws/) — acesse para gerar uma estimativa personalizada e atualizada com os preços vigentes. Para o AWS Learn Lab, os créditos disponíveis cobrem esse custo por várias sessões de ~4h, já que os recursos são destruídos ao final de cada sessão com `terraform destroy`.
