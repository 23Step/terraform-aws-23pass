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

## Testing & CI Security

- **Fork isolation**: [`.github/workflows/ci.yml`](.github/workflows/ci.yml) runs exclusively on `push` and `pull_request` (never `pull_request_target`) with `permissions: { contents: read }`, `persist-credentials: false`, and zero AWS credentials—using inline provider mocks, LocalStack, and an ephemeral local mock policy server.
- **Keyless maintainer-only sandbox E2E**: [`.github/workflows/e2e-live.yml`](.github/workflows/e2e-live.yml) runs only via `workflow_dispatch` with strict `choice` inputs, enforces `github.repository_owner == '23Step' && github.ref == 'refs/heads/main'`, authenticates via keyless AWS OIDC inside the protected `e2e-sandbox` GitHub Environment (`id-token: write` at job level only), avoids `${{ ... }}` shell interpolation, and guarantees `terraform destroy` in `if: always()`.
- **Immutable Action pinning**: All GitHub Actions are pinned to verified full 40-character commit SHAs.
