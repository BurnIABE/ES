# Prompt à donner à Claude (session avec accès à ton PC Windows)

> Copie tout le bloc ci-dessous dans une session Claude Code reliée à ton PC.

```
Objectif : déployer n8n en HTTPS sur AWS (Free Tier), de bout en bout, sur MON PC Windows.

Contexte :
- Le dépôt GitHub BurnIABE/ES, branche claude/confident-lamport-z378yr, contient le dossier N8N/ :
  - user-data.sh   : script de démarrage EC2 (Amazon Linux 2023) qui installe Docker, n8n et Caddy
                     (reverse proxy avec HTTPS Let's Encrypt automatique).
  - deploy-aws.ps1 : script PowerShell qui crée le groupe de sécurité (ports 80/443), l'instance
                     t3.micro (ou t2.micro), une IP fixe (Elastic IP) et affiche l'URL finale.
  - deploy-aws.sh  : même chose en Bash.
- Région : eu-west-3 (Paris).
- Nom de domaine : [n8n.MONDOMAINE.com, ou "aucun" pour utiliser sslip.io gratuitement]
- Email Let's Encrypt : [MON EMAIL, ou vide]

Étapes à faire, dans l'ordre, en vérifiant chaque résultat :
1. Vérifie que git et AWS CLI v2 sont installés (`git --version`, `aws --version`).
   S'il manque AWS CLI, installe-le : `winget install -e --id Amazon.AWSCLI`.
2. Vérifie que AWS est configuré : `aws sts get-caller-identity`.
   Si ça échoue, arrête-toi et demande-moi de lancer `aws configure` moi-même
   (ne me demande JAMAIS mes clés dans le chat).
3. Clone ou mets à jour le dépôt, puis va sur la branche claude/confident-lamport-z378yr.
4. Dans le dossier N8N, lance :
   - sans domaine : `powershell -ExecutionPolicy Bypass -File .\deploy-aws.ps1`
   - avec domaine : `powershell -ExecutionPolicy Bypass -File .\deploy-aws.ps1 -Domain <domaine> -Email <email>`
5. Récupère l'IP et l'URL affichées.
   - Avec domaine : dis-moi exactement quel enregistrement DNS A créer (nom → IP).
6. Attends environ 3 minutes, puis vérifie que l'URL HTTPS répond (`curl -I https://...`).
   Réessaie quelques fois si le certificat n'est pas encore prêt.
7. Donne-moi en 3 lignes maximum : l'URL, l'IP et ce qu'il me reste à faire
   (créer le compte propriétaire n8n immédiatement).

Règles :
- Ne relance pas le déploiement si une instance "n8n" existe déjà (le script le détecte).
- Reste dans le Free Tier : une seule instance, 20 Go de disque.
- Réponse finale très courte.
```
