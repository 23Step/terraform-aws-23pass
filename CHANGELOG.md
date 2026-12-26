# Changelog

All notable changes to `terraform-aws-23pass` will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-12-26

### Added

- Root module composing `cognito-oidc` and `site-guard-ecs` behind feature toggles (`enable_cognito_oidc`, `enable_site_guard_ecs`).
- `modules/cognito-oidc`: Provisions an AWS Cognito User Pool OIDC Identity Provider (`aws_cognito_identity_provider`) wired to `https://auth.23pass.com` (`openid profile pass23:assurance` scopes, `sub` username mapping, customizable claim mappings) and an optional Authorization Code `aws_cognito_user_pool_client`.
- `modules/site-guard-ecs`: Provisions AWS Secrets Manager secret management (or BYO secret ARN), least-privilege ECS task execution and task IAM roles, CloudWatch Log Group, Fargate `aws_ecs_task_definition` running `ghcr.io/23step/23pass-authd:latest` with `/readyz` healthcheck and optional reverse-proxy sidecar container, optional `aws_ecs_service` + `aws_security_group`, and reusable `authd_container_definition_json` output.
- Standalone runnable examples under `examples/complete`, `examples/cognito-oidc-only`, and `examples/site-guard-ecs-only`.
- GitHub Actions CI running `terraform fmt -check`, `terraform validate`, `tflint`, and OpenTofu validation.
