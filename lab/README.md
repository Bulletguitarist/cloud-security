# Hands-on lab (AWS)
Uses no EC2 or NAT gateway. Logs and storage can still cost a little, so set a billing budget and destroy after testing.

## Run
Do not use root keys. Configure an admin identity with MFA for this lab account, then:
```bash
cd lab
aws sts get-caller-identity
terraform init
terraform validate
terraform plan -var="alert_email=you@example.com"
terraform apply -var="alert_email=you@example.com"
```
Confirm the SNS subscription from your email, or no alerts arrive.

## Test
```bash
# Security group change -> sg-changes alarm
SG=$(aws ec2 describe-security-groups --region ap-south-1 --filters Name=group-name,Values=seclab-web --query 'SecurityGroups[0].GroupId' --output text)
aws ec2 authorize-security-group-ingress --region ap-south-1 --group-id $SG --protocol tcp --port 8080 --cidr 10.0.0.0/16
aws ec2 revoke-security-group-ingress --region ap-south-1 --group-id $SG --protocol tcp --port 8080 --cidr 10.0.0.0/16
```
For `unauthorized-api`: give `seclab-auditor` a console password, set up MFA (name the device `seclab-auditor`), sign in and try to create an S3 bucket.

Alarms can take several minutes.

## Clean up
```bash
terraform destroy -var="alert_email=you@example.com"
```
