# =============================================================================
# modules/networking/variables.tf
# TODO: Ajuste os CIDRs ou AZs conforme a região alvo
# =============================================================================

variable "project_name" {
  description = "Prefixo para nomeação dos recursos de rede"
  type        = string
}

variable "ssh_allowed_cidr" {
  description = "CIDR autorizado para SSH na EC2 (porta 22)"
  type        = string
}
