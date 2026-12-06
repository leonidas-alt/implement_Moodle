# =============================================================================
# modules/networking/outputs.tf
# TODO: Adicione outputs extras se novos recursos de rede forem criados
# =============================================================================

output "vpc_id" {
  description = "ID da VPC criada"
  value       = aws_vpc.main.id
}

output "public_subnet_id" {
  description = "ID da subnet pública (onde a EC2 será colocada)"
  value       = aws_subnet.public.id
}

output "private_subnet_ids" {
  description = "Lista de IDs das subnets privadas (usadas pelo aws_db_subnet_group)"
  value       = [aws_subnet.private_a.id, aws_subnet.private_b.id]
}

output "ec2_sg_id" {
  description = "ID do Security Group da EC2"
  value       = aws_security_group.ec2.id
}

output "rds_sg_id" {
  description = "ID do Security Group do RDS"
  value       = aws_security_group.rds.id
}
