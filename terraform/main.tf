# =============================================================================
# main.tf — Integração dos módulos networking, database e compute
#
# Fluxo de dependências:
#   networking → database (private_subnet_ids, rds_sg_id)
#   networking → compute  (public_subnet_id, ec2_sg_id)
#   database   → compute  (rds_endpoint → db_host)
#
# TODO: Ajuste as variáveis em terraform.tfvars antes de executar terraform apply
# =============================================================================

# -----------------------------------------------------------------------------
# Módulo: networking
# Provisiona: VPC, subnets, IGW, route tables, SG EC2 e SG RDS
# -----------------------------------------------------------------------------
module "networking" {
  source = "./modules/networking"

  project_name     = var.project_name
  ssh_allowed_cidr = var.ssh_allowed_cidr
}

# -----------------------------------------------------------------------------
# Módulo: database
# Provisiona: aws_db_subnet_group + aws_db_instance PostgreSQL 15
# Depende do networking para obter as subnets privadas e o SG do RDS
# -----------------------------------------------------------------------------
module "database" {
  source = "./modules/database"

  project_name       = var.project_name
  private_subnet_ids = module.networking.private_subnet_ids
  security_group_id  = module.networking.rds_sg_id
  db_name            = var.db_name
  db_username        = var.db_username
  db_password        = var.db_password
}

# -----------------------------------------------------------------------------
# Módulo: compute
# Provisiona: AMI data source, LabRole data source, aws_key_pair, aws_instance
# Depende do networking (subnet pública, SG EC2) e do database (endpoint RDS)
# -----------------------------------------------------------------------------
module "compute" {
  source = "./modules/compute"

  project_name       = var.project_name
  subnet_id          = module.networking.public_subnet_id
  security_group_id  = module.networking.ec2_sg_id
  key_name           = var.key_name
  public_key_path    = var.public_key_path
  public_key_content = var.public_key_content

  # Endpoint do RDS passado para o user_data.sh via templatefile()
  db_host           = module.database.rds_endpoint
  db_name           = var.db_name
  db_username       = var.db_username
  db_password       = var.db_password
  moodle_admin_pass = var.moodle_admin_pass
}
