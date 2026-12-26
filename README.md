# Terraform & OpenTofu Module: AWS for 23Pass, 23Verify & 23Vault

[![CI](https://github.com/23Step/terraform-aws-23pass/actions/workflows/ci.yml/badge.svg)](https://github.com/23Step/terraform-aws-23pass/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Official **Terraform** and **OpenTofu** module for integrating **Amazon Web Services (AWS)** (`hashicorp/aws` `v5.50+` / `v6.x`) with the **23Step** identity & trust suite — **23Pass**, **23Verify**, and **23Vault**.

## Site Guard vs. 3FA Login (Clear Separation)

This repository separates 23Pass's two AWS integration patterns into independent, composable submodules:

- **3FA Login / CIAM (`modules/cognito-oidc`)**: Wires **Amazon Cognito User Pools** to `https://auth.23pass.com` as an OIDC Identity Provider (`openid profile pass23:assurance`), with `sub` username mapping, custom assurance claim mappings (`kyc_strength`, `country`), and an optional Authorization Code App Client.
- **Zero-Code Site Guard Sidecar (`modules/site-guard-ecs`)**: Deploys `ghcr.io/23step/23pass-authd:latest` on **Amazon ECS Fargate** with AWS Secrets Manager injection, least-privilege IAM roles, CloudWatch Logs, `/readyz` healthchecks, an optional companion reverse-proxy container, an optional ALB-wired ECS Service, and a reusable `authd_container_definition_json` output for attaching `23pass-authd` to existing ECS task definitions.

## Submodules

| Module | Registry Source | What It Provisions |
| --- | --- | --- |
| **Root (all-in-one)** | `23Step/23pass/aws` | Composes `cognito-oidc` and `site-guard-ecs` behind explicit feature toggles (`enable_cognito_oidc`, `enable_site_guard_ecs`) |
| **Cognito OIDC (3FA / CIAM)** | `23Step/23pass/aws//modules/cognito-oidc` | `aws_cognito_identity_provider` (`provider_type = "OIDC"`) and optional `aws_cognito_user_pool_client` (Authorization Code flow) |
| **ECS Fargate Site Guard** | `23Step/23pass/aws//modules/site-guard-ecs` | Secrets Manager secret (or BYO ARN), least-privilege execution/task IAM roles, CloudWatch Log Group, Fargate `aws_ecs_task_definition` (`23pass-authd` + optional reverse-proxy sidecar), and optional `aws_ecs_service` + `aws_security_group` |

## Quick Start

### 1. Amazon Cognito User Pool OIDC (23Pass 3FA Login)

```hcl
module "cognito_oidc" {
  source  = "23Step/23pass/aws//modules/cognito-oidc"
  version = "~> 1.0"

  user_pool_id              = var.cognito_user_pool_id
  aws_region                = "ap-southeast-2"
  cognito_domain_prefix     = "acme-au"
  pass23_oidc_client_id     = var.pass23_oidc_client_id
  pass23_oidc_client_secret = var.pass23_oidc_client_secret

  custom_attribute_mapping = {
    "custom:kyc_strength" = "kyc_strength"
    "custom:country"      = "country"
  }

  create_user_pool_client = true
  client_callback_urls    = ["https://app.acme.com.au/api/auth/callback/cognito"]
}
```

After applying, register `module.cognito_oidc.cognito_callback_uri` in **23Pass Dashboard -> Login & OIDC -> AWS Cognito client -> Allowed Redirect URIs**.

### 2. Zero-Code ECS Fargate Site Guard Sidecar (`23pass-authd`)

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

> **Embedding into an existing ECS task definition:** Leave `create_ecs_service = false` and `enable_proxy_container = false`, then merge `jsondecode(module.site_guard_ecs.authd_container_definition_json)` directly into your application task's `container_definitions` list.

## Security Highlights

- **Secrets Manager injection only**: `PASS23_SECRET_KEY` is never placed in plaintext container environment variables; BYO `existing_secret_arn` keeps secrets completely out of Terraform state.
- **Least-privilege IAM**: The execution role can read only the single 23Pass secret ARN and write only to its dedicated CloudWatch log group; the task role starts with zero IAM permissions.
- **Hardened container defaults**: `readonlyRootFilesystem = true`, `PASS23_LOCK_PROXY_MODE = "true"`, `PASS23_TRUSTED_GEO_PROVIDER = "cloudfront"`, `/readyz` healthchecks, and ECS deployment circuit breaker rollback.
- **Sydney-first defaults**: Defaults to `ap-southeast-2` (Sydney) for Australian data sovereignty.

## Requirements

| Name | Version |
| --- | --- |
| `terraform` / `tofu` | `>= 1.6.0` |
| `hashicorp/aws` | `>= 5.50.0, < 7.0.0` |

## Examples

- [`examples/complete`](examples/complete) — Both Amazon Cognito OIDC and ECS Fargate Site Guard sidecar in one configuration
- [`examples/cognito-oidc-only`](examples/cognito-oidc-only) — Minimal Cognito User Pool OIDC IdP + App Client
- [`examples/site-guard-ecs-only`](examples/site-guard-ecs-only) — Minimal ECS Fargate `23pass-authd` sidecar + ALB service

## Testing & CI Security

- **Fork-safe zero-secret CI ([`.github/workflows/ci.yml`](.github/workflows/ci.yml))**: Runs on `push` and `pull_request` (never `pull_request_target`) with `permissions: { contents: read }`, `persist-credentials: false`, and zero AWS credentials. Executes `terraform fmt`/`validate`/`test`, `tofu validate`/`test` (inline `mock_provider` tests in [`tests/`](tests/)), `tflint`, and a real zero-secret LocalStack + `23pass-authd` runtime E2E (`e2e-localstack-and-authd`) that applies `modules/site-guard-ecs` against `localstack/localstack:4.0`, verifies zero drift and teardown, and boots `ghcr.io/23step/23pass-authd:latest` (`--read-only`) using the rendered `authd_container_definition_json`.
- **Maintainer-only live sandbox E2E ([`.github/workflows/e2e-live.yml`](.github/workflows/e2e-live.yml))**: `workflow_dispatch`-only with strict `choice` inputs, guarded by `github.repository_owner == '23Step' && github.ref == 'refs/heads/main'` and isolated to the protected `e2e-sandbox` GitHub Environment using keyless AWS OIDC (`id-token: write` scoped strictly to the job). Applies ephemeral `e2e-<run_id>` resources, asserts zero drift, and guarantees teardown in `if: always()`.
- **Supply-chain hardening**: Every GitHub Action across all workflows is pinned to an immutable full 40-character commit SHA.

## Official 23Step Terraform & OpenTofu Modules

| Repository | Registry Source | Site Guard (Route Guard) | 3FA Login & Enterprise SSO |
| --- | --- | --- | --- |
| [`23Step/terraform-azuread-23pass`](https://github.com/23Step/terraform-azuread-23pass) | `23Step/23pass/azuread` | — *(see `azurerm`)* | Entra ID EAM 3FA/4FA, secretless WIF/SAML SSO, 9 App Roles, My Apps tiles, Conditional Access |
| [`23Step/terraform-cloudflare-23pass`](https://github.com/23Step/terraform-cloudflare-23pass) | `23Step/23pass/cloudflare` | Customer-owned Edge Worker (`@23pass/node`) + custom domains / routes | Cloudflare Zero Trust Access OIDC IdP (`pkce_enabled = true`) + policies & apps |
| [`23Step/terraform-aws-23pass`](https://github.com/23Step/terraform-aws-23pass) | `23Step/23pass/aws` | ECS Fargate `23pass-authd` proxy sidecar + Secrets Manager | AWS Cognito User Pool OIDC IdP + app client |
| [`23Step/terraform-google-23pass`](https://github.com/23Step/terraform-google-23pass) | `23Step/23pass/google` | Sydney Cloud Run v2 `23pass-authd` sidecar/service + Secret Manager | GCP Identity Platform / Firebase Auth OIDC IdP |
| [`23Step/terraform-azurerm-23pass`](https://github.com/23Step/terraform-azurerm-23pass) | `23Step/23pass/azurerm` | Azure Container Apps `23pass-authd` sidecar + Key Vault | — *(see `azuread`)* |
| [`23Step/terraform-kubernetes-23pass`](https://github.com/23Step/terraform-kubernetes-23pass) | `23Step/23pass/kubernetes` | Hardened `23pass-authd` Deployment, Service, PDB, NetworkPolicy + NGINX/Traefik/Envoy-Istio wiring | — |
| [`23Step/terraform-okta-23pass`](https://github.com/23Step/terraform-okta-23pass) | `23Step/23pass/okta` | — | Okta OIDC/SAML Dashboard SSO, 9 RBAC groups, bookmark tiles + upstream OIDC 3FA IdP & discovery routing |
| [`23Step/terraform-auth0-23pass`](https://github.com/23Step/terraform-auth0-23pass) | `23Step/23pass/auth0` | — | Auth0 Enterprise OIDC connection + Node 22 Post-Login Action enforcing `kyc_strength`, country & FIDO2 hardware keys |
| [`23Step/terraform-keycloak-23pass`](https://github.com/23Step/terraform-keycloak-23pass) | `23Step/23pass/keycloak` | — | Keycloak (`keycloak/keycloak`) OIDC/SAML Dashboard SSO, 9 RBAC groups + upstream OIDC broker with claim mappers |
| [`23Step/terraform-pingone-23pass`](https://github.com/23Step/terraform-pingone-23pass) | `23Step/23pass/pingone` | — | PingOne OIDC/SAML Dashboard SSO, 9 RBAC groups + upstream external OIDC 3FA IdP |

## Security & License

- See [SECURITY.md](SECURITY.md) for responsible disclosure.
- Licensed under the [MIT License](LICENSE).
