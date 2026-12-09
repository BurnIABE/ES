#!/bin/bash
# Déploie n8n sur une EC2 Free Tier. Prérequis : AWS CLI configuré (aws configure)
set -e
REGION=${REGION:-eu-west-3}
TYPE=${TYPE:-t3.micro}
cd "$(dirname "$0")"
AMI=$(aws ssm get-parameter --region $REGION --name /aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64 --query Parameter.Value --output text)
SG=$(aws ec2 create-security-group --region $REGION --group-name n8n-sg --description n8n --query GroupId --output text 2>/dev/null || \
     aws ec2 describe-security-groups --region $REGION --group-names n8n-sg --query 'SecurityGroups[0].GroupId' --output text)
aws ec2 authorize-security-group-ingress --region $REGION --group-id $SG --protocol tcp --port 5678 --cidr 0.0.0.0/0 2>/dev/null || true
aws ec2 authorize-security-group-ingress --region $REGION --group-id $SG --protocol tcp --port 22 --cidr 0.0.0.0/0 2>/dev/null || true
ID=$(aws ec2 run-instances --region $REGION --image-id $AMI --instance-type $TYPE --security-group-ids $SG \
  --user-data file://user-data.sh --block-device-mappings 'DeviceName=/dev/xvda,Ebs={VolumeSize=20}' \
  --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=n8n}]' --query 'Instances[0].InstanceId' --output text)
aws ec2 wait instance-running --region $REGION --instance-ids $ID
IP=$(aws ec2 describe-instances --region $REGION --instance-ids $ID --query 'Reservations[0].Instances[0].PublicIpAddress' --output text)
echo "n8n prêt dans ~3 min : http://$IP:5678"
