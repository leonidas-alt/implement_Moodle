#!/bin/bash
# =============================================================================
# user_data.sh — Script de inicialização da EC2 (Amazon Linux 2023)
#
# Executado automaticamente no primeiro boot da instância pelo cloud-init.
# Variáveis injetadas pelo templatefile() do Terraform:
#   ${db_host}          — endpoint do RDS (host:porta)
#   ${db_name}          — nome do banco de dados
#   ${db_username}      — usuário do banco de dados
#   ${db_password}      — senha do banco de dados
#   ${moodle_admin_pass} — senha do administrador do Moodle
#
# TODO: Ajuste a versão do Moodle ou as tags de imagem conforme necessário
# =============================================================================

set -euo pipefail

# Redireciona stdout e stderr para o log do cloud-init para diagnóstico
exec > >(tee /var/log/user-data.log | logger -t user-data) 2>&1

echo "=== [1/5] Atualizando pacotes do sistema ==="
# TODO: Remova pacotes opcionais (git, vim) se quiser reduzir o tempo de boot
dnf update -y
dnf install -y docker git vim

echo "=== [2/5] Habilitando e iniciando o Docker ==="
# Habilita o serviço Docker para iniciar automaticamente em reboots futuros
systemctl enable --now docker

# Adiciona o usuário padrão ao grupo docker para permitir uso sem sudo
usermod -aG docker ec2-user

echo "=== [3/5] Instalando Docker Compose v2 como plugin CLI ==="
# TODO: Ajuste a URL se quiser fixar uma versão específica do Compose
mkdir -p /usr/local/lib/docker/cli-plugins
curl -fsSL \
  "https://github.com/docker/compose/releases/latest/download/docker-compose-linux-x86_64" \
  -o /usr/local/lib/docker/cli-plugins/docker-compose
chmod +x /usr/local/lib/docker/cli-plugins/docker-compose

# Verifica instalação
docker compose version

echo "=== [4/5] Criando arquivos de configuração do Moodle ==="
# TODO: Ajuste o diretório de trabalho se necessário
WORKDIR="/opt/moodle"
mkdir -p "$WORKDIR"
cd "$WORKDIR"

# Cria o arquivo .env com as variáveis injetadas pelo templatefile()
# O db_host do RDS vem no formato "host:porta" — separamos o host aqui
DB_HOST=$(echo "${db_host}" | cut -d':' -f1)

cat > "$WORKDIR/.env" <<EOF
# Gerado automaticamente pelo user_data.sh — não edite manualmente
# TODO: Para alterar configurações, edite o terraform.tfvars e reaplique

POSTGRES_DB=${db_name}
POSTGRES_USER=${db_username}
POSTGRES_PASSWORD=${db_password}

MOODLE_DATABASE_HOST=$DB_HOST
MOODLE_DATABASE_PORT_NUMBER=5432
MOODLE_DATABASE_NAME=${db_name}
MOODLE_DATABASE_USER=${db_username}
MOODLE_DATABASE_PASSWORD=${db_password}

MOODLE_USERNAME=admin
MOODLE_PASSWORD=${moodle_admin_pass}
MOODLE_SITE_NAME=Moodle Challenge
EOF

# Cria o docker-compose.yml apontando para a imagem pública do Moodle
# (usa bitnami/moodle — sem precisar fazer build local na EC2)
# TODO: Substitua pela sua imagem customizada se preferir
cat > "$WORKDIR/docker-compose.yml" <<'COMPOSEOF'
# =============================================================================
# docker-compose.yml gerado pelo user_data.sh na EC2
# TODO: Ajuste a versão da imagem ou variáveis extras conforme necessário
# =============================================================================
services:
  moodle:
    image: bitnami/moodle:latest
    restart: unless-stopped
    ports:
      - "80:8080"
    env_file:
      - .env
    environment:
      - MOODLE_DATABASE_TYPE=pgsql
      - MOODLE_DATABASE_HOST=$${MOODLE_DATABASE_HOST}
      - MOODLE_DATABASE_PORT_NUMBER=$${MOODLE_DATABASE_PORT_NUMBER}
      - MOODLE_DATABASE_NAME=$${MOODLE_DATABASE_NAME}
      - MOODLE_DATABASE_USER=$${MOODLE_DATABASE_USER}
      - MOODLE_DATABASE_PASSWORD=$${MOODLE_DATABASE_PASSWORD}
      - MOODLE_USERNAME=$${MOODLE_USERNAME}
      - MOODLE_PASSWORD=$${MOODLE_PASSWORD}
      - MOODLE_SITE_NAME=$${MOODLE_SITE_NAME}
    volumes:
      - moodle_data:/bitnami/moodle
      - moodle_www:/bitnami/moodledata

volumes:
  moodle_data:
  moodle_www:
COMPOSEOF

echo "=== [5/5] Iniciando o Moodle com Docker Compose ==="
# TODO: Adicione --build se estiver usando uma imagem local customizada
docker compose -f "$WORKDIR/docker-compose.yml" up -d

echo "=== Boot concluido. Moodle iniciando em background. ==="
echo "=== Aguarde ~3-5 minutos e acesse http://<EC2_DNS_PUBLICO> ==="
