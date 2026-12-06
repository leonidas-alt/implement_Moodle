# =============================================================================
# modules/compute/outputs.tf
# TODO: Adicione outputs extras se precisar (ex: ec2_private_ip para debugging)
# =============================================================================

output "ec2_public_dns" {
  description = "DNS público da EC2 — use para acessar o Moodle e rodar o health-check.sh"
  value       = aws_instance.moodle.public_dns
}

output "ec2_public_ip" {
  description = "IP público da instância EC2"
  value       = aws_instance.moodle.public_ip
}

output "instance_id" {
  description = "ID da instância EC2 — útil para comandos AWS CLI e debugging"
  value       = aws_instance.moodle.id
}
