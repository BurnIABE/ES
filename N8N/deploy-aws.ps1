# Deploie n8n (HTTPS auto) sur une EC2 Free Tier - Windows PowerShell
# Prerequis : AWS CLI v2 installe + "aws configure" fait
# Usage :
#   .\deploy-aws.ps1                                         -> https://n8n.<ip>.sslip.io
#   .\deploy-aws.ps1 -Domain n8n.mondomaine.com -Email moi@mail.com
param(
  [string]$Domain = "",
  [string]$Email  = "",
  [string]$Region = "eu-west-3",
  [string]$Type   = "t3.micro"
)
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
function Aws { $out = & aws @args; if ($LASTEXITCODE -ne 0) { throw "aws $args a echoue" }; return $out }

Write-Host "Compte AWS :" (Aws sts get-caller-identity --query Account --output text)

# Deja deploye ?
$existing = & aws ec2 describe-instances --region $Region --filters "Name=tag:Name,Values=n8n" "Name=instance-state-name,Values=pending,running" --query "Reservations[].Instances[].PublicIpAddress" --output text
if ($existing) { Write-Host "Instance n8n deja en place : $existing (rien a faire)"; exit 0 }

# Free Tier : t3.micro si eligible, sinon t2.micro
$ft = & aws ec2 describe-instance-types --region $Region --instance-types $Type --query "InstanceTypes[0].FreeTierEligible" --output text
if ($ft -ne "True") { $Type = "t2.micro"; Write-Host "Type -> t2.micro (Free Tier)" }

$ami = Aws ssm get-parameter --region $Region --name /aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64 --query Parameter.Value --output text

$sg = & aws ec2 describe-security-groups --region $Region --filters "Name=group-name,Values=n8n-sg" --query "SecurityGroups[0].GroupId" --output text
if (-not $sg -or $sg -eq "None") { $sg = Aws ec2 create-security-group --region $Region --group-name n8n-sg --description n8n --query GroupId --output text }
foreach ($p in 80, 443) {
  & aws ec2 authorize-security-group-ingress --region $Region --group-id $sg --protocol tcp --port $p --cidr 0.0.0.0/0 2>$null | Out-Null
}

# user-data : remplace les variables, force LF, UTF-8 sans BOM
$ud = (Get-Content user-data.sh -Raw) -replace "`r`n", "`n" -replace "__DOMAIN__", $Domain -replace "__EMAIL__", $Email
$udFile = Join-Path $env:TEMP "n8n-user-data.sh"
[IO.File]::WriteAllText($udFile, $ud)

$id = Aws ec2 run-instances --region $Region --image-id $ami --instance-type $Type --security-group-ids $sg `
  --user-data "file://$udFile" `
  --block-device-mappings "DeviceName=/dev/xvda,Ebs={VolumeSize=20,VolumeType=gp3}" `
  --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=n8n}]" `
  --query "Instances[0].InstanceId" --output text
Write-Host "Instance $id en demarrage..."
Aws ec2 wait instance-running --region $Region --instance-ids $id | Out-Null

# IP fixe
$alloc = Aws ec2 allocate-address --region $Region --tag-specifications "ResourceType=elastic-ip,Tags=[{Key=Name,Value=n8n}]" --query AllocationId --output text
Aws ec2 associate-address --region $Region --instance-id $id --allocation-id $alloc | Out-Null
$ip = Aws ec2 describe-addresses --region $Region --allocation-ids $alloc --query "Addresses[0].PublicIp" --output text

Write-Host ""
Write-Host "IP fixe : $ip"
if ($Domain) {
  Write-Host "-> Cree un enregistrement DNS A : $Domain -> $ip"
  Write-Host "-> Puis ouvre https://$Domain (certificat genere automatiquement des que le DNS repond)"
} else {
  Write-Host ("-> n8n pret dans ~3 min : https://n8n." + ($ip -replace '\.', '-') + ".sslip.io")
}
