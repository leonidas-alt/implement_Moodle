# =============================================================================
# modules/database/outputs.tf
# TODO: Adicione outputs extras se forem necessários (ex: db_name, db_username)
# =============================================================================

output "rds_endpoint" {
  description = "Endpoint do RDS (host:porta) — passado para o módulo compute via db_host"
  value       = aws_db_instance.moodle.endpoint
}

output "rds_port" {
  description = "Porta do RDS PostgreSQL"
  value       = aws_db_instance.moodle.port
}
