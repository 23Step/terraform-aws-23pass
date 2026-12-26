# ---------------------------------------------------------------------------
# Feature Toggles & Shared Inputs
# ---------------------------------------------------------------------------

variable "enable_cognito_oidc" {
  type        = bool
  default     = false
  description = "Deploy 23Pass as an Amazon Cognito User Pool OIDC Identity Provider (3FA Login / CIAM)."
}

variable "enable_site_guard_ecs" {
  type        = bool
  default     = false
  description = "Deploy 23pass-authd as a zero-code Site Guard sidecar on Amazon ECS Fargate."
}

variable "aws_region" {
  type        = string
  default     = "ap-southeast-2"
  description = "AWS region (defaults to ap-southeast-2 Sydney)."
}

variable "pass23_auth_origin" {
  type        = string
  default     = "https://auth.23pass.com"
  description = "Base origin URL of the 23Pass authentication and OIDC control plane."
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Common AWS resource tags applied across created resources."
}

# ---------------------------------------------------------------------------
# AWS Cognito OIDC Inputs (used when enable_cognito_oidc = true)
# ---------------------------------------------------------------------------

variable "cognito_user_pool_id" {
  type        = string
  default     = null
  description = "Target Amazon Cognito User Pool ID. Required when enable_cognito_oidc = true."
}

variable "cognito_provider_name" {
  type        = string
  default     = "23Pass"
  description = "Identity provider name registered on the Cognito User Pool."
}

variable "cognito_pass23_oidc_client_id" {
  type        = string
  default     = null
  description = "23Pass OIDC 3FA Provider client_id (AWS Cognito preset). Required when enable_cognito_oidc = true."
}

variable "cognito_pass23_oidc_client_secret" {
  type        = string
  default     = null
  sensitive   = true
  description = "23Pass OIDC 3FA Provider client_secret. Required when enable_cognito_oidc = true."
}

variable "cognito_authorize_scopes" {
  type        = string
  default     = "openid profile pass23:assurance"
  description = "Space-delimited OIDC scopes requested from 23Pass."
}

variable "cognito_attributes_request_method" {
  type        = string
  default     = "GET"
  description = "HTTP method Cognito uses to fetch OIDC UserInfo claims (\"GET\" or \"POST\")."
}

variable "cognito_custom_attribute_mapping" {
  type        = map(string)
  default     = {}
  description = "Optional Cognito attribute mappings merged with { username = \"sub\" }."
}

variable "cognito_domain_prefix" {
  type        = string
  default     = null
  description = "Optional Cognito Hosted UI domain prefix used to derive cognito_callback_uri."
}

variable "cognito_custom_domain" {
  type        = string
  default     = null
  description = "Optional Cognito custom domain overriding cognito_domain_prefix when computing cognito_callback_uri."
}

variable "cognito_create_user_pool_client" {
  type        = bool
  default     = false
  description = "Create an Amazon Cognito User Pool App Client wired to the 23Pass OIDC IdP."
}

variable "cognito_user_pool_client_name" {
  type        = string
  default     = "23pass-web-client"
  description = "Name of the optional Cognito User Pool App Client."
}

variable "cognito_generate_client_secret" {
  type        = bool
  default     = false
  description = "Generate a client secret for the optional Cognito App Client."
}

variable "cognito_additional_identity_providers" {
  type        = list(string)
  default     = []
  description = "Optional additional identity providers enabled on the created Cognito App Client."
}

variable "cognito_client_oauth_scopes" {
  type        = list(string)
  default     = ["openid", "profile", "email"]
  description = "OAuth scopes permitted on the optional Cognito App Client."
}

variable "cognito_client_callback_urls" {
  type        = list(string)
  default     = []
  description = "Allowed OAuth callback URLs for the optional Cognito App Client."
}

variable "cognito_client_logout_urls" {
  type        = list(string)
  default     = []
  description = "Optional allowed logout URLs for the optional Cognito App Client."
}

# ---------------------------------------------------------------------------
# ECS Fargate Site Guard Inputs (used when enable_site_guard_ecs = true)
# ---------------------------------------------------------------------------

variable "ecs_name" {
  type        = string
  default     = "pass23-site-guard"
  description = "Base name for the ECS task definition, IAM roles, log group, and optional ECS service."
}

variable "ecs_pass23_site_key" {
  type        = string
  default     = null
  description = "23Pass Site Guard public site key (pk_live_...). Required when enable_site_guard_ecs = true."
}

variable "ecs_pass23_secret_key" {
  type        = string
  default     = null
  sensitive   = true
  description = "Optional 23Pass Site Guard secret key written to a managed Secrets Manager secret version."
}

variable "ecs_existing_secret_arn" {
  type        = string
  default     = null
  description = "Optional ARN of an existing Secrets Manager secret holding PASS23_SECRET_KEY."
}

variable "ecs_secret_name" {
  type        = string
  default     = null
  description = "Optional Secrets Manager secret name when ecs_existing_secret_arn is null."
}

variable "ecs_kms_key_id" {
  type        = string
  default     = null
  description = "Optional KMS key ARN encrypting the Secrets Manager secret."
}

variable "ecs_secret_recovery_window_in_days" {
  type        = number
  default     = 30
  description = "Secrets Manager recovery window in days."
}

variable "ecs_authd_image" {
  type        = string
  default     = "ghcr.io/23step/23pass-authd:latest"
  description = "Container image URI for 23pass-authd."
}

variable "ecs_authd_port" {
  type        = number
  default     = 2323
  description = "TCP listening port for 23pass-authd."
}

variable "ecs_trusted_geo_provider" {
  type        = string
  default     = "cloudfront"
  description = "PASS23_TRUSTED_GEO_PROVIDER setting for 23pass-authd."
}

variable "ecs_proxy_type" {
  type        = string
  default     = "nginx"
  description = "PASS23_PROXY_TYPE setting for 23pass-authd."
}

variable "ecs_proxy_mode" {
  type        = string
  default     = "standard"
  description = "PASS23_PROXY_MODE setting for 23pass-authd."
}

variable "ecs_trusted_proxy_hops" {
  type        = number
  default     = 1
  description = "PASS23_TRUSTED_PROXY_HOPS setting for 23pass-authd."
}

variable "ecs_extra_env_vars" {
  type        = map(string)
  default     = {}
  description = "Optional extra environment variables passed to 23pass-authd."
}

variable "ecs_cpu" {
  type        = number
  default     = 256
  description = "Fargate task CPU units."
}

variable "ecs_memory" {
  type        = number
  default     = 512
  description = "Fargate task memory in MiB."
}

variable "ecs_log_group_name" {
  type        = string
  default     = null
  description = "Optional CloudWatch Log Group name."
}

variable "ecs_log_retention_days" {
  type        = number
  default     = 30
  description = "CloudWatch Log Group retention in days."
}

variable "ecs_log_group_kms_key_id" {
  type        = string
  default     = null
  description = "Optional KMS key ARN encrypting the CloudWatch Log Group."
}

variable "ecs_enable_ecr_pull" {
  type        = bool
  default     = false
  description = "Grant read-only ECR pull permissions to the ECS execution role."
}

variable "ecs_ecr_repository_arns" {
  type        = list(string)
  default     = []
  description = "Optional ECR repository ARNs scoped when ecs_enable_ecr_pull = true."
}

variable "ecs_enable_proxy_container" {
  type        = bool
  default     = false
  description = "Include a companion reverse-proxy container alongside 23pass-authd in the Fargate task."
}

variable "ecs_proxy_container_name" {
  type        = string
  default     = "reverse-proxy"
  description = "Container name for the optional reverse-proxy container."
}

variable "ecs_proxy_image" {
  type        = string
  default     = null
  description = "Container image URI for the optional reverse-proxy container."
}

variable "ecs_proxy_port" {
  type        = number
  default     = 8080
  description = "Listening port for the optional reverse-proxy container."
}

variable "ecs_proxy_env_vars" {
  type        = map(string)
  default     = {}
  description = "Optional environment variables passed to the reverse-proxy container."
}

variable "ecs_create_ecs_service" {
  type        = bool
  default     = false
  description = "Provision an ECS Fargate service and dedicated security group."
}

variable "ecs_cluster_arn" {
  type        = string
  default     = null
  description = "ECS Cluster ARN (required when ecs_create_ecs_service = true)."
}

variable "ecs_vpc_id" {
  type        = string
  default     = null
  description = "VPC ID (required when ecs_create_ecs_service = true)."
}

variable "ecs_subnet_ids" {
  type        = list(string)
  default     = []
  description = "Subnet IDs for the ECS service (required when ecs_create_ecs_service = true)."
}

variable "ecs_desired_count" {
  type        = number
  default     = 2
  description = "Desired Fargate task count when ecs_create_ecs_service = true."
}

variable "ecs_assign_public_ip" {
  type        = bool
  default     = false
  description = "Assign a public IP to Fargate tasks."
}

variable "ecs_target_group_arn" {
  type        = string
  default     = null
  description = "Optional ALB/NLB target group ARN attached to the ECS service."
}

variable "ecs_ingress_security_group_ids" {
  type        = list(string)
  default     = []
  description = "Optional source security group IDs allowed to reach the ECS service."
}

variable "ecs_ingress_cidr_blocks" {
  type        = list(string)
  default     = []
  description = "Optional IPv4 CIDR blocks allowed to reach the ECS service."
}

variable "ecs_additional_security_group_ids" {
  type        = list(string)
  default     = []
  description = "Optional additional security group IDs attached to the ECS service ENIs."
}

variable "ecs_allow_all_egress" {
  type        = bool
  default     = false
  description = "Allow all outbound traffic from the ECS task security group (default restricts egress to TCP 443)."
}
