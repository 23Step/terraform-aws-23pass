module "cognito_oidc" {
  source = "./modules/cognito-oidc"
  count  = var.enable_cognito_oidc ? 1 : 0

  user_pool_id                  = var.cognito_user_pool_id
  aws_region                    = var.aws_region
  provider_name                 = var.cognito_provider_name
  pass23_oidc_client_id         = var.cognito_pass23_oidc_client_id
  pass23_oidc_client_secret     = var.cognito_pass23_oidc_client_secret
  pass23_auth_origin            = var.pass23_auth_origin
  authorize_scopes              = var.cognito_authorize_scopes
  attributes_request_method     = var.cognito_attributes_request_method
  custom_attribute_mapping      = var.cognito_custom_attribute_mapping
  cognito_domain_prefix         = var.cognito_domain_prefix
  cognito_custom_domain         = var.cognito_custom_domain
  create_user_pool_client       = var.cognito_create_user_pool_client
  user_pool_client_name         = var.cognito_user_pool_client_name
  generate_client_secret        = var.cognito_generate_client_secret
  additional_identity_providers = var.cognito_additional_identity_providers
  client_oauth_scopes           = var.cognito_client_oauth_scopes
  client_callback_urls          = var.cognito_client_callback_urls
  client_logout_urls            = var.cognito_client_logout_urls
}

module "site_guard_ecs" {
  source = "./modules/site-guard-ecs"
  count  = var.enable_site_guard_ecs ? 1 : 0

  name                           = var.ecs_name
  aws_region                     = var.aws_region
  pass23_site_key                = var.ecs_pass23_site_key
  pass23_secret_key              = var.ecs_pass23_secret_key
  existing_secret_arn            = var.ecs_existing_secret_arn
  secret_name                    = var.ecs_secret_name
  kms_key_id                     = var.ecs_kms_key_id
  secret_recovery_window_in_days = var.ecs_secret_recovery_window_in_days
  pass23_auth_origin             = var.pass23_auth_origin
  authd_image                    = var.ecs_authd_image
  authd_port                     = var.ecs_authd_port
  trusted_geo_provider           = var.ecs_trusted_geo_provider
  proxy_type                     = var.ecs_proxy_type
  proxy_mode                     = var.ecs_proxy_mode
  trusted_proxy_hops             = var.ecs_trusted_proxy_hops
  extra_env_vars                 = var.ecs_extra_env_vars
  cpu                            = var.ecs_cpu
  memory                         = var.ecs_memory
  log_group_name                 = var.ecs_log_group_name
  log_retention_days             = var.ecs_log_retention_days
  log_group_kms_key_id           = var.ecs_log_group_kms_key_id
  enable_ecr_pull                = var.ecs_enable_ecr_pull
  ecr_repository_arns            = var.ecs_ecr_repository_arns
  enable_proxy_container         = var.ecs_enable_proxy_container
  proxy_container_name           = var.ecs_proxy_container_name
  proxy_image                    = var.ecs_proxy_image
  proxy_port                     = var.ecs_proxy_port
  proxy_env_vars                 = var.ecs_proxy_env_vars
  create_ecs_service             = var.ecs_create_ecs_service
  cluster_arn                    = var.ecs_cluster_arn
  vpc_id                         = var.ecs_vpc_id
  subnet_ids                     = var.ecs_subnet_ids
  desired_count                  = var.ecs_desired_count
  assign_public_ip               = var.ecs_assign_public_ip
  target_group_arn               = var.ecs_target_group_arn
  ingress_security_group_ids     = var.ecs_ingress_security_group_ids
  ingress_cidr_blocks            = var.ecs_ingress_cidr_blocks
  additional_security_group_ids  = var.ecs_additional_security_group_ids
  allow_all_egress               = var.ecs_allow_all_egress
  tags                           = var.tags
}
