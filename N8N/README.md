# n8n

- **Local** : `docker compose up -d` → http://localhost:5678
- **AWS (Free Tier)** : `aws configure` puis `./deploy-aws.sh` → URL affichée.
- **Ou à la main** : EC2 → Lancer une instance → Amazon Linux 2023, `t3.micro` (Free Tier), ouvrir le port 5678, coller `user-data.sh` dans « Données utilisateur ».
