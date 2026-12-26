output "cognito_oidc" {
  description = "Cognito OIDC IdP name, App Client ID, and /oauth2/idpresponse callback URI."
  value       = module.pass23_aws.cognito_oidc
}

output "site_guard_ecs" {
  description = "ECS Fargate task definition, service ARN, IAM roles, and reusable sidecar JSON."
  value       = module.pass23_aws.site_guard_ecs
}
