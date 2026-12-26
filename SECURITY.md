# Security Policy

## Reporting a Vulnerability

If you discover a security issue in `terraform-aws-23pass`, please report it privately rather than opening a public GitHub issue:

- **Email**: security@23step.com
- **Security Advisory**: Use GitHub's private vulnerability reporting on `23Step/terraform-aws-23pass`

Please include reproduction steps, affected module path/version, and potential impact. We aim to acknowledge reports within 2 business days.

## Security Design Principles

- **Secrets Manager injection, never plaintext env vars**: `modules/site-guard-ecs` injects `PASS23_SECRET_KEY` via ECS `secrets` from AWS Secrets Manager and supports bring-your-own `existing_secret_arn` (or out-of-band secret population) so `sk_live_...` keys never need to live in Terraform state.
- **Least-privilege IAM roles**: The ECS execution role is scoped strictly to `secretsmanager:GetSecretValue` on the single 23Pass secret ARN and CloudWatch log stream writes on the single log group; the ECS task role starts with zero AWS IAM permissions.
- **Hardened sidecar defaults**: `23pass-authd` runs with `readonlyRootFilesystem = true`, `PASS23_LOCK_PROXY_MODE = "true"`, `PASS23_TRUSTED_GEO_PROVIDER = "cloudfront"`, and readiness checks against `http://127.0.0.1:2323/readyz`.
- **Safe Cognito defaults**: `modules/cognito-oidc` enables `prevent_user_existence_errors = "ENABLED"`, `enable_token_revocation = true`, and Authorization Code flow (`allowed_oauth_flows = ["code"]`).
