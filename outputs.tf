output "cognito_oidc" {
  description = "Outputs from the cognito-oidc submodule (null when enable_cognito_oidc = false)."
  value = var.enable_cognito_oidc ? {
    identity_provider_name = module.cognito_oidc[0].identity_provider_name
    cognito_callback_uri   = module.cognito_oidc[0].cognito_callback_uri
    user_pool_client_id    = module.cognito_oidc[0].user_pool_client_id
    pass23_setup_summary   = module.cognito_oidc[0].pass23_setup_summary
  } : null
}

output "site_guard_ecs" {
  description = "Outputs from the site-guard-ecs submodule (null when enable_site_guard_ecs = false)."
  value = var.enable_site_guard_ecs ? {
    task_definition_arn             = module.site_guard_ecs[0].task_definition_arn
    service_arn                     = module.site_guard_ecs[0].service_arn
    secret_arn                      = module.site_guard_ecs[0].secret_arn
    execution_role_arn              = module.site_guard_ecs[0].execution_role_arn
    task_role_arn                   = module.site_guard_ecs[0].task_role_arn
    log_group_name                  = module.site_guard_ecs[0].log_group_name
    security_group_id               = module.site_guard_ecs[0].security_group_id
    authd_container_definition_json = module.site_guard_ecs[0].authd_container_definition_json
  } : null
}
