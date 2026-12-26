# AWS ECS Fargate Site Guard Only Example

Minimal configuration provisioning a hardened **ECS Fargate `23pass-authd` task definition**, least-privilege IAM roles, CloudWatch Log Group, and reusable `authd_container_definition_json` output backed by an existing AWS Secrets Manager secret.

```bash
terraform init
terraform apply \
  -var="pass23_site_key=pk_live_..." \
  -var="existing_secret_arn=arn:aws:secretsmanager:ap-southeast-2:123456789012:secret:pass23-secret-key"
```
