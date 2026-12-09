#!/bin/bash
# Script de démarrage EC2 (Amazon Linux 2023) : Docker + n8n + Caddy (HTTPS auto)
DOMAIN="__DOMAIN__"   # ex: n8n.mondomaine.com (vide = <IP>.sslip.io)
EMAIL="__EMAIL__"     # email Let's Encrypt (optionnel)
dnf install -y docker
systemctl enable --now docker
mkdir -p /usr/local/lib/docker/cli-plugins
curl -sSL https://github.com/docker/compose/releases/latest/download/docker-compose-linux-x86_64 -o /usr/local/lib/docker/cli-plugins/docker-compose
chmod +x /usr/local/lib/docker/cli-plugins/docker-compose
fallocate -l 2G /swapfile && chmod 600 /swapfile && mkswap /swapfile && swapon /swapfile
echo '/swapfile swap swap defaults 0 0' >> /etc/fstab
IP=$(curl -s http://checkip.amazonaws.com)
case "$DOMAIN" in ""|__DOMAIN__) DOMAIN="n8n.$(echo $IP | tr . -).sslip.io";; esac
case "$EMAIL" in __EMAIL__) EMAIL="";; esac
mkdir -p /opt/n8n && cd /opt/n8n
cat > Caddyfile <<EOC
{
  ${EMAIL:+email $EMAIL}
}
$DOMAIN {
  reverse_proxy n8n:5678
}
EOC
cat > docker-compose.yml <<EOC
services:
  n8n:
    image: docker.n8n.io/n8nio/n8n:latest
    restart: unless-stopped
    environment:
      - N8N_HOST=$DOMAIN
      - N8N_PROTOCOL=https
      - WEBHOOK_URL=https://$DOMAIN/
      - GENERIC_TIMEZONE=Europe/Paris
    volumes: [n8n_data:/home/node/.n8n]
  caddy:
    image: caddy:2
    restart: unless-stopped
    ports: ["80:80", "443:443"]
    volumes:
      - ./Caddyfile:/etc/caddy/Caddyfile
      - caddy_data:/data
volumes:
  n8n_data:
  caddy_data:
EOC
echo "$DOMAIN" > /opt/n8n/DOMAIN
docker compose up -d
