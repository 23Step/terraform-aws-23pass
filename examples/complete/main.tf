module "pass23_aws" {
  source = "../.."

  aws_region = var.aws_region

  # 1. Amazon Cognito User Pool OIDC Identity Provider (3FA Login / CIAM)
  enable_cognito_oidc               = true
  cognito_user_pool_id              = var.cognito_user_pool_id
  cognito_domain_prefix             = var.cognito_domain_prefix
  cognito_pass23_oidc_client_id     = var.pass23_oidc_client_id
  cognito_pass23_oidc_client_secret = var.pass23_oidc_client_secret
  cognito_custom_attribute_mapping = {
    "custom:kyc_strength" = "kyc_strength"
    "custom:country"      = "country"
  }
  cognito_create_user_pool_client = true
  cognito_client_callback_urls    = ["https://app.example.com.au/api/auth/callback/cognito"]
  cognito_client_logout_urls      = ["https://app.example.com.au"]

  # 2. Zero-Code ECS Fargate Site Guard Sidecar (23pass-authd + Reverse Proxy)
  enable_site_guard_ecs          = true
  ecs_name                       = "acme-site-guard"
  ecs_pass23_site_key            = var.pass23_site_key
  ecs_existing_secret_arn        = var.existing_secret_arn
  ecs_enable_proxy_container     = true
  ecs_proxy_image                = var.proxy_image
  ecs_proxy_port                 = 8080
  ecs_enable_ecr_pull            = true
  ecs_create_ecs_service         = true
  ecs_cluster_arn                = var.ecs_cluster_arn
  ecs_vpc_id                     = var.vpc_id
  ecs_subnet_ids                 = var.private_subnet_ids
  ecs_target_group_arn           = var.alb_target_group_arn
  ecs_ingress_security_group_ids = [var.alb_security_group_id]
  ecs_allow_all_egress           = true

  tags = {
    ManagedBy = "terraform"
    Suite     = "23pass"
  }
}
