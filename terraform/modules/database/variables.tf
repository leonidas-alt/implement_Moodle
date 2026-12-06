# =============================================================================
# modules/database/variables.tf
# TODO: Ajuste a classe ou versão do engine conforme necessário
# =============================================================================

variable "project_name" {
  description = "Prefixo para nomeação dos recursos de banco de dados"
  type        = string
}

variable "private_subnet_ids" {
  description = "IDs das subnets privadas (mínimo 2 AZs) para o aws_db_subnet_group"
  type        = list(string)
}

variable "security_group_id" {
  description = "ID do Security Group do RDS (criado pelo módulo networking)"
  type        = string
}

variable "db_name" {
  description = "Nome do banco de dados criado no RDS"
  type        = string
}

variable "db_username" {
  description = "Usuário master do RDS PostgreSQL"
  type        = string
}

variable "db_password" {
  description = "Senha do usuário master — nunca commite este valor"
  type        = string
  sensitive   = true
}
