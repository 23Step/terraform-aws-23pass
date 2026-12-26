# AWS ECS Fargate Site Guard Sidecar (`23pass-authd`) — Zero-Code Route Guard

Deploys **`ghcr.io/23step/23pass-authd:latest`** on **Amazon ECS Fargate** with AWS Secrets Manager injection, least-privilege IAM roles, CloudWatch Logs, `/readyz` container healthchecks, an optional companion reverse-proxy container, and an optional ECS Fargate service.

## What This Module Creates

1. **AWS Secrets Manager Secret** (`aws_secretsmanager_secret` + optional `aws_secretsmanager_secret_version`, or reuse `existing_secret_arn`) for `PASS23_SECRET_KEY`.
2. **Least-Privilege IAM Roles** (`aws_iam_role` + `aws_iam_role_policy`):
   - Execution role scoped strictly to `secretsmanager:GetSecretValue` on the single secret ARN and CloudWatch log stream writes on the dedicated log group.
   - Task role with zero default AWS API permissions.
3. **CloudWatch Log Group** (`aws_cloudwatch_log_group`) with configurable retention.
4. **ECS Fargate Task Definition** (`aws_ecs_task_definition`) running `23pass-authd` on port `2323` with `readonlyRootFilesystem = true`, `PASS23_LOCK_PROXY_MODE = "true"`, `PASS23_TRUSTED_GEO_PROVIDER = "cloudfront"`, and a native `/readyz` healthcheck, plus an optional reverse-proxy sidecar container (`enable_proxy_container = true`).
5. **Optional ECS Service & Security Group** (`aws_ecs_service`, `aws_security_group`, `aws_vpc_security_group_*_rule`) with deployment circuit breaker rollback enabled.
6. **Reusable Sidecar Output** (`output.authd_container_definition_json`) so teams with an existing ECS task definition can embed `23pass-authd` directly alongside their existing NGINX, Traefik, Caddy, or Envoy container.

## Usage

```hcl
module "site_guard_ecs" {
  source  = "23Step/23pass/aws//modules/site-guard-ecs"
  version = "~> 1.0"

  name                = "acme-site-guard"
  aws_region          = "ap-southeast-2"
  pass23_site_key     = var.pass23_site_key
  existing_secret_arn = var.pass23_secret_arn

  enable_proxy_container     = true
  proxy_image                = "${var.ecr_registry}/acme-nginx-proxy:1.4.0"
  proxy_port                 = 8080
  enable_ecr_pull            = true
  create_ecs_service         = true
  cluster_arn                = var.ecs_cluster_arn
  vpc_id                     = var.vpc_id
  subnet_ids                 = var.private_subnet_ids
  target_group_arn           = var.alb_target_group_arn
  ingress_security_group_ids = [var.alb_security_group_id]
  allow_all_egress           = true
}
```
