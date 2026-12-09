# n8n

- **Local** : `docker compose up -d` → http://localhost:5678
- **AWS + HTTPS** : `aws configure` puis
  - avec ton domaine : `DOMAIN=n8n.mondomaine.com EMAIL=moi@mail.com ./deploy-aws.sh`, puis enregistrement DNS **A** → IP affichée
  - sans domaine : `./deploy-aws.sh` → `https://n8n.<ip>.sslip.io` (gratuit)
- HTTPS automatique (Let's Encrypt) via Caddy.
