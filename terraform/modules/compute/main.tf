# =============================================================================
# modules/compute/main.tf — EC2 Amazon Linux 2023 com Moodle via Docker
# TODO: Ajuste o instance_type (t3.medium) conforme a carga esperada
# =============================================================================

# -----------------------------------------------------------------------------
# Data source: AMI mais recente do Amazon Linux 2023
# Usar data source garante que o apply sempre use a AMI mais atual disponível
# -----------------------------------------------------------------------------
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# -----------------------------------------------------------------------------
# Data source: IAM Instance Profile "LabRole" fornecido pelo AWS Learn Lab
#
# IMPORTANTE: nunca declare resource "aws_iam_role" ou "aws_iam_instance_profile"
# no Learn Lab — o ambiente bloqueia criação de recursos IAM. Usar data source
# referencia o LabRole pré-existente sem tentar criá-lo.
# TODO: Em conta real fora do Learn Lab, crie seu próprio instance profile
# -----------------------------------------------------------------------------
data "aws_iam_instance_profile" "lab_role" {
  name = "LabInstanceProfile"
}

# -----------------------------------------------------------------------------
# Key Pair — permite acesso SSH à instância
# A chave pública é lida do arquivo local informado em var.public_key_path
# TODO: Gere o par de chaves com: ssh-keygen -t rsa -b 4096 -f ~/.ssh/moodle-key
# -----------------------------------------------------------------------------
resource "aws_key_pair" "moodle" {
  key_name   = var.key_name
  public_key = var.public_key_content != "" ? var.public_key_content : file(var.public_key_path)

  tags = {
    Name = "${var.project_name}-key-pair"
  }
}

# -----------------------------------------------------------------------------
# Instância EC2 principal
#
# Decisões de design:
#   - t3.medium: 2 vCPU + 4 GB RAM — mínimo recomendado pelo Moodle para Docker
#   - AMI al2023: Amazon Linux 2023 usa dnf (compatível com o user_data.sh)
#   - iam_instance_profile: referencia LabRole via data source (sem criar IAM)
#   - user_data: templatefile() injeta as variáveis de DB e Moodle no script
# TODO: Adicione ebs_optimized = true e encrypted = true para maior segurança
# -----------------------------------------------------------------------------
resource "aws_instance" "moodle" {
  ami                    = data.aws_ami.al2023.id
  instance_type          = "t3.medium"
  subnet_id              = var.subnet_id
  vpc_security_group_ids = [var.security_group_id]
  key_name               = aws_key_pair.moodle.key_name
  iam_instance_profile   = data.aws_iam_instance_profile.lab_role.name

  # Injeta o script de boot com as variáveis de banco de dados e Moodle
  user_data = templatefile("${path.module}/user_data.sh", {
    db_host           = var.db_host
    db_name           = var.db_name
    db_username       = var.db_username
    db_password       = var.db_password
    moodle_admin_pass = var.moodle_admin_pass
  })

  # Volume raiz com 20 GB — suficiente para o SO + Docker images
  # TODO: Aumente para 30+ GB se precisar de mais imagens ou logs
  root_block_device {
    volume_size = 20
    volume_type = "gp3"
  }

  tags = {
    Name = "${var.project_name}-ec2"
  }
}
