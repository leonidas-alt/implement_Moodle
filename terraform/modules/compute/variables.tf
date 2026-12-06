# =============================================================================
# modules/compute/variables.tf
# TODO: Ajuste o instance_type se precisar de mais recursos
# =============================================================================

variable "project_name" {
  description = "Prefixo para nomeação dos recursos de compute"
  type        = string
}

variable "subnet_id" {
  description = "ID da subnet pública onde a EC2 será colocada"
  type        = string
}

variable "security_group_id" {
  description = "ID do Security Group da EC2 (criado pelo módulo networking)"
  type        = string
}

variable "key_name" {
  description = "Nome do key pair para acesso SSH"
  type        = string
}

variable "public_key_path" {
  description = "Caminho local para o arquivo de chave pública SSH (usado apenas no deploy local — no CI use public_key_content)"
  type        = string
  default     = "~/.ssh/moodle-key.pub"
}

variable "public_key_content" {
  description = "Conteúdo da chave pública SSH (usado no CI/CD via secret — se preenchido, tem precedência sobre public_key_path)"
  type        = string
  default     = ""
}

# -----------------------------------------------------------------------------
# Variáveis de banco de dados — repassadas ao user_data.sh via templatefile()
# -----------------------------------------------------------------------------

variable "db_host" {
  description = "Endpoint do RDS (host:porta) — obtido do output do módulo database"
  type        = string
}

variable "db_name" {
  description = "Nome do banco de dados"
  type        = string
}

variable "db_username" {
  description = "Usuário do banco de dados"
  type        = string
}

variable "db_password" {
  description = "Senha do banco de dados — injetada no user_data.sh"
  type        = string
  sensitive   = true
}

variable "moodle_admin_pass" {
  description = "Senha do administrador do Moodle — injetada no user_data.sh"
  type        = string
  sensitive   = true
}
