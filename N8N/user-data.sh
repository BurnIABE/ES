#!/bin/bash
# Script de démarrage EC2 (Amazon Linux 2023) : installe Docker + n8n
dnf install -y docker
systemctl enable --now docker
mkdir -p /usr/local/lib/docker/cli-plugins
curl -sSL https://github.com/docker/compose/releases/latest/download/docker-compose-linux-x86_64 -o /usr/local/lib/docker/cli-plugins/docker-compose
chmod +x /usr/local/lib/docker/cli-plugins/docker-compose
# Swap 2 Go (t3.micro = 1 Go RAM)
fallocate -l 2G /swapfile && chmod 600 /swapfile && mkswap /swapfile && swapon /swapfile
echo '/swapfile swap swap defaults 0 0' >> /etc/fstab
mkdir -p /opt/n8n && cd /opt/n8n
IP=$(curl -s http://checkip.amazonaws.com)
cat > docker-compose.yml <<EOC
services:
  n8n:
    image: docker.n8n.io/n8nio/n8n:latest
    restart: unless-stopped
    ports: ["5678:5678"]
    environment:
      - N8N_HOST=$IP
      - N8N_SECURE_COOKIE=false
      - WEBHOOK_URL=http://$IP:5678/
      - GENERIC_TIMEZONE=Europe/Paris
    volumes: [n8n_data:/home/node/.n8n]
volumes:
  n8n_data:
EOC
docker compose up -d
