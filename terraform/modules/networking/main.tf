# =============================================================================
# modules/networking/main.tf — VPC, subnets, IGW, route tables e security groups
# TODO: Ajuste os CIDRs ou adicione mais subnets conforme a necessidade
# =============================================================================

# -----------------------------------------------------------------------------
# VPC principal
# enable_dns_hostnames = true é obrigatório para que o RDS e a EC2 recebam
# nomes DNS internos resolvíveis dentro da VPC
# -----------------------------------------------------------------------------
resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.project_name}-vpc"
  }
}

# -----------------------------------------------------------------------------
# Subnet pública — EC2 fica aqui; map_public_ip_on_launch fornece IP público
# automaticamente sem precisar de Elastic IP
# -----------------------------------------------------------------------------
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "us-east-1a"
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project_name}-public"
  }
}

# -----------------------------------------------------------------------------
# Subnets privadas — RDS exige ao menos 2 AZs distintas no subnet group
# -----------------------------------------------------------------------------
resource "aws_subnet" "private_a" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.2.0/24"
  availability_zone = "us-east-1a"

  tags = {
    Name = "${var.project_name}-private-a"
  }
}

resource "aws_subnet" "private_b" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.3.0/24"
  availability_zone = "us-east-1b"

  tags = {
    Name = "${var.project_name}-private-b"
  }
}

# -----------------------------------------------------------------------------
# Internet Gateway — porta de entrada/saída da subnet pública para a Internet
# -----------------------------------------------------------------------------
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-igw"
  }
}

# -----------------------------------------------------------------------------
# Route Table pública com rota padrão apontando para o IGW
# -----------------------------------------------------------------------------
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name = "${var.project_name}-rt-public"
  }
}

# Associa a route table pública à subnet pública
resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# -----------------------------------------------------------------------------
# Security Group da EC2
# Ingresso: HTTP (80) aberto para todos; SSH (22) restrito ao CIDR configurado
# Egresso: irrestrito (necessário para instalar Docker e baixar imagens no boot)
# TODO: Restrinja a porta 22 ao seu IP antes de um deploy real
# -----------------------------------------------------------------------------
resource "aws_security_group" "ec2" {
  name        = "${var.project_name}-sg-ec2"
  description = "Acesso HTTP publico e SSH restrito para a instancia Moodle"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "HTTP publico"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "SSH restrito"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.ssh_allowed_cidr]
  }

  egress {
    description = "Egresso irrestrito"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-sg-ec2"
  }
}

# -----------------------------------------------------------------------------
# Security Group do RDS
# Ingresso: PostgreSQL (5432) somente a partir do SG da EC2 — nunca 0.0.0.0/0
# Sem egresso externo: o RDS não precisa iniciar conexões para fora
# TODO: Nunca adicione regra cidr_blocks = ["0.0.0.0/0"] na porta 5432
# -----------------------------------------------------------------------------
resource "aws_security_group" "rds" {
  name        = "${var.project_name}-sg-rds"
  description = "Acesso PostgreSQL somente a partir do SG da EC2"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "PostgreSQL a partir do SG da EC2"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.ec2.id]
  }

  egress {
    description = "Egresso irrestrito"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-sg-rds"
  }
}
