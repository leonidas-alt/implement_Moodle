# =============================================================================
# outputs.tf — Saídas do módulo raiz
# Exibidas após terraform apply e disponíveis via terraform output
# TODO: Adicione outputs extras conforme novas integrações forem necessárias
# =============================================================================

output "ec2_public_dns" {
  description = "DNS público da instância EC2 — use para acessar o Moodle e rodar o health-check.sh"
  value       = module.compute.ec2_public_dns
}

output "rds_endpoint" {
  description = "Endpoint do RDS PostgreSQL (host:porta) — use na configuração do Moodle"
  value       = module.database.rds_endpoint
}

output "vpc_id" {
  description = "ID da VPC criada pelo módulo networking"
  value       = module.networking.vpc_id
}
