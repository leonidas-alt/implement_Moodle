# =============================================================================
# modules/database/main.tf — RDS PostgreSQL 15 em subnets privadas
# TODO: Ajuste allocated_storage ou instance_class conforme o ambiente
# =============================================================================

# -----------------------------------------------------------------------------
# Subnet Group — o RDS exige ao menos 2 AZs distintas; passamos as duas
# subnets privadas criadas pelo módulo networking
# -----------------------------------------------------------------------------
resource "aws_db_subnet_group" "main" {
  name        = "${var.project_name}-db-subnet-group"
  description = "Subnet group do RDS Moodle - cobre 2 AZs privadas"
  subnet_ids  = var.private_subnet_ids

  tags = {
    Name = "${var.project_name}-db-subnet-group"
  }
}

# -----------------------------------------------------------------------------
# Instância RDS PostgreSQL 17
#
# Decisões de design:
#   - db.t3.micro: menor custo dentro do Learn Lab (Free Tier eligible)
#   - 20 GB gp2: suficiente para o Moodle em uso educacional
#   - publicly_accessible = false: acesso apenas pela EC2 via subnet privada
#   - skip_final_snapshot = true: evita custo de snapshot ao destruir o RDS
#     (TODO: mude para false em ambientes com dados reais)
# -----------------------------------------------------------------------------
resource "aws_db_instance" "moodle" {
  identifier        = "${var.project_name}-rds"
  engine            = "postgres"
  engine_version    = "17"
  instance_class    = "db.t3.micro"
  allocated_storage = 20
  storage_type      = "gp2"

  db_name  = var.db_name
  username = var.db_username
  password = var.db_password

  allow_major_version_upgrade = true

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [var.security_group_id]

  # Nunca acessível pela Internet — apenas pela EC2 na VPC
  publicly_accessible = false

  # TODO: Mude para false em ambientes com dados persistentes reais
  skip_final_snapshot = true

  # Desabilita backups automáticos para reduzir custo no Learn Lab
  # TODO: Habilite em produção (backup_retention_period >= 7)
  backup_retention_period = 0

  tags = {
    Name = "${var.project_name}-rds"
  }
}
