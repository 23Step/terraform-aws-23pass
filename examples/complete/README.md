# Complete Example — AWS Cognito OIDC + ECS Fargate Site Guard

Deploys both **Amazon Cognito User Pool OIDC** (3FA Login / CIAM) and an **ECS Fargate `23pass-authd` Site Guard sidecar service** behind an ALB in `ap-southeast-2` (Sydney).

## Usage

```bash
terraform init
terraform plan \
  -var="cognito_user_pool_id=ap-southeast-2_XXXXXXXXX" \
  -var="cognito_domain_prefix=acme-au" \
  -var="pass23_oidc_client_id=<CLIENT_ID>" \
  -var="pass23_oidc_client_secret=<CLIENT_SECRET>" \
  -var="pass23_site_key=pk_live_..." \
  -var="existing_secret_arn=arn:aws:secretsmanager:ap-southeast-2:123456789012:secret:pass23-secret-key" \
  -var="ecs_cluster_arn=arn:aws:ecs:ap-southeast-2:123456789012:cluster/prod" \
  -var="vpc_id=vpc-0123456789abcdef0" \
  -var='private_subnet_ids=["subnet-aaa","subnet-bbb"]' \
  -var="alb_target_group_arn=arn:aws:elasticloadbalancing:ap-southeast-2:123456789012:targetgroup/site-guard/0123456789abcdef" \
  -var="alb_security_group_id=sg-0123456789abcdef0" \
  -var="proxy_image=123456789012.dkr.ecr.ap-southeast-2.amazonaws.com/acme-nginx-proxy:1.0.0"
```
