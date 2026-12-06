# =============================================================================
# variables.tf — Variáveis de entrada do módulo raiz
# Preencha os valores reais em terraform.tfvars (não commitar)
# TODO: Ajuste os defaults conforme o ambiente alvo
# =============================================================================

# -----------------------------------------------------------------------------
# AWS / Região
# -----------------------------------------------------------------------------

variable "aws_region" {
  description = "Região AWS onde os recursos serão provisionados"
  type        = string
  default     = "us-east-1"
}

# -----------------------------------------------------------------------------
# Projeto
# -----------------------------------------------------------------------------

variable "project_name" {
  description = "Prefixo usado para nomear todos os recursos AWS (ex: moodle-challenge)"
  type        = string
  default     = "moodle-challenge"
}

# -----------------------------------------------------------------------------
# Acesso SSH
# -----------------------------------------------------------------------------

variable "ssh_allowed_cidr" {
  description = "CIDR autorizado a acessar a EC2 via SSH (porta 22). Use seu IP: $(curl -s ifconfig.me)/32"
  type        = string
  default     = "0.0.0.0/0" # TODO: Restrinja ao seu IP em produção — nunca deixe aberto em ambientes reais
}

variable "key_name" {
  description = "Nome do key pair criado na AWS (aws_key_pair resource no módulo compute)"
  type        = string
  default     = "moodle-key"
}

variable "public_key_path" {
  description = "Caminho local para a chave pública SSH (ex: ~/.ssh/moodle-key.pub)"
  type        = string
  default     = "~/.ssh/moodle-key.pub"
}

variable "public_key_content" {
  description = "Conteúdo da chave pública SSH — usado no CI via secret SSH_PUBLIC_KEY"
  type        = string
  default     = ""
}

# -----------------------------------------------------------------------------
# Banco de dados (RDS PostgreSQL)
# -----------------------------------------------------------------------------

variable "db_name" {
  description = "Nome do banco de dados criado no RDS"
  type        = string
  default     = "moodle"
}

variable "db_username" {
  description = "Usuário master do RDS PostgreSQL"
  type        = string
  default     = "moodle"
}

variable "db_password" {
  description = "Senha do usuário master do RDS — marque como sensitive e nunca commite"
  type        = string
  sensitive   = true
}

# -----------------------------------------------------------------------------
# Moodle
# -----------------------------------------------------------------------------

variable "moodle_admin_pass" {
  description = "Senha do administrador do Moodle injetada via user_data.sh"
  type        = string
  sensitive   = true
}
