#!/bin/bash
# Déploie n8n (HTTPS) sur une EC2 Free Tier. Prérequis : AWS CLI configuré (aws configure)
# Usage : DOMAIN=n8n.mondomaine.com EMAIL=moi@mail.com ./deploy-aws.sh   (sans DOMAIN → <IP>.sslip.io)
set -e
REGION=${REGION:-eu-west-3}
TYPE=${TYPE:-t3.micro}
cd "$(dirname "$0")"
EX=$(aws ec2 describe-instances --region $REGION --filters Name=tag:Name,Values=n8n Name=instance-state-name,Values=pending,running --query 'Reservations[].Instances[].PublicIpAddress' --output text)
[ -n "$EX" ] && { echo "Instance n8n déjà en place : $EX"; exit 0; }
AMI=$(aws ssm get-parameter --region $REGION --name /aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64 --query Parameter.Value --output text)
SG=$(aws ec2 create-security-group --region $REGION --group-name n8n-sg --description n8n --query GroupId --output text 2>/dev/null || \
     aws ec2 describe-security-groups --region $REGION --group-names n8n-sg --query 'SecurityGroups[0].GroupId' --output text)
for P in 80 443; do
  aws ec2 authorize-security-group-ingress --region $REGION --group-id $SG --protocol tcp --port $P --cidr 0.0.0.0/0 2>/dev/null || true
done
aws ec2 revoke-security-group-ingress --region $REGION --group-id $SG --protocol tcp --port 5678 --cidr 0.0.0.0/0 2>/dev/null || true
UD=$(mktemp); sed -e "s|__DOMAIN__|${DOMAIN:-}|" -e "s|__EMAIL__|${EMAIL:-}|" user-data.sh > $UD
ID=$(aws ec2 run-instances --region $REGION --image-id $AMI --instance-type $TYPE --security-group-ids $SG \
  --user-data file://$UD --block-device-mappings 'DeviceName=/dev/xvda,Ebs={VolumeSize=20}' \
  --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=n8n}]' --query 'Instances[0].InstanceId' --output text)
aws ec2 wait instance-running --region $REGION --instance-ids $ID
# IP fixe (Elastic IP, gratuite tant qu'attachée à une instance allumée)
ALLOC=$(aws ec2 allocate-address --region $REGION --query AllocationId --output text)
aws ec2 associate-address --region $REGION --instance-id $ID --allocation-id $ALLOC >/dev/null
IP=$(aws ec2 describe-addresses --region $REGION --allocation-ids $ALLOC --query 'Addresses[0].PublicIp' --output text)
if [ -n "$DOMAIN" ]; then
  echo "1) Crée un enregistrement DNS A : $DOMAIN → $IP"
  echo "→ https://$DOMAIN"
else
  echo "n8n prêt dans ~3 min : https://n8n.${IP//./-}.sslip.io"
fi
