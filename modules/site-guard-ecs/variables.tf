variable "name" {
  type        = string
  default     = "pass23-site-guard"
  description = "Base name for the ECS task definition family, IAM roles, CloudWatch log group, and optional ECS service."

  validation {
    condition     = can(regex("^[a-zA-Z0-9_-]{2,64}$", var.name))
    error_message = "name must be 2 to 64 characters containing letters, numbers, underscores, or hyphens."
  }
}

variable "aws_region" {
  type        = string
  default     = "ap-southeast-2"
  description = "AWS region for CloudWatch awslogs configuration (defaults to ap-southeast-2 Sydney)."

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]+$", var.aws_region))
    error_message = "aws_region must be a valid AWS region identifier (for example, ap-southeast-2)."
  }
}

variable "pass23_site_key" {
  type        = string
  nullable    = false
  description = "23Pass Site Guard public site key (pk_live_... or pk_test_...)."

  validation {
    condition     = length(trimspace(var.pass23_site_key)) > 0
    error_message = "pass23_site_key must be a non-empty string."
  }
}

variable "pass23_secret_key" {
  type        = string
  default     = null
  sensitive   = true
  description = "Optional 23Pass Site Guard secret key (sk_live_...) written to a managed Secrets Manager secret version. Omit to use existing_secret_arn or populate the secret out-of-band."
}

variable "existing_secret_arn" {
  type        = string
  default     = null
  description = "Optional ARN of an existing AWS Secrets Manager secret storing PASS23_SECRET_KEY. When null, this module creates a dedicated secret."
}

variable "secret_name" {
  type        = string
  default     = null
  description = "Optional Secrets Manager secret name when existing_secret_arn is null (defaults to <name>/pass23-secret-key)."
}

variable "kms_key_id" {
  type        = string
  default     = null
  description = "Optional KMS key ARN used to encrypt the Secrets Manager secret and granted kms:Decrypt to the ECS execution role."
}

variable "secret_recovery_window_in_days" {
  type        = number
  default     = 30
  description = "Number of days Secrets Manager waits before permanently deleting a managed secret (0 or 7-30)."
}

variable "pass23_auth_origin" {
  type        = string
  default     = "https://auth.23pass.com"
  description = "Base origin URL of the 23Pass authentication and policy control plane."

  validation {
    condition     = startswith(trimspace(var.pass23_auth_origin), "https://")
    error_message = "pass23_auth_origin must use HTTPS."
  }
}

variable "authd_image" {
  type        = string
  default     = "ghcr.io/23step/23pass-authd:latest"
  description = "Container image URI for the 23pass-authd sidecar (pin to an immutable version tag or digest in production)."
}

variable "authd_port" {
  type        = number
  default     = 2323
  description = "TCP port that 23pass-authd listens on inside the Fargate task."
}

variable "trusted_geo_provider" {
  type        = string
  default     = "cloudfront"
  description = "Trusted geo header provider passed to PASS23_TRUSTED_GEO_PROVIDER (auto, edge, cloudflare, vercel, cloudfront, gcp, or none)."

  validation {
    condition     = contains(["auto", "edge", "cloudflare", "vercel", "cloudfront", "gcp", "none"], var.trusted_geo_provider)
    error_message = "trusted_geo_provider must be one of auto, edge, cloudflare, vercel, cloudfront, gcp, or none."
  }
}

variable "proxy_type" {
  type        = string
  default     = "nginx"
  description = "Reverse proxy flavor passed to PASS23_PROXY_TYPE (auto, nginx, traefik, caddy, or envoy)."

  validation {
    condition     = contains(["auto", "nginx", "traefik", "caddy", "envoy"], var.proxy_type)
    error_message = "proxy_type must be one of auto, nginx, traefik, caddy, or envoy."
  }
}

variable "proxy_mode" {
  type        = string
  default     = "standard"
  description = "Default subrequest mode passed to PASS23_PROXY_MODE (\"standard\" for Traefik/Caddy/Envoy or \"nginx\" for NGINX auth_request)."

  validation {
    condition     = contains(["standard", "nginx"], var.proxy_mode)
    error_message = "proxy_mode must be \"standard\" or \"nginx\"."
  }
}

variable "trusted_proxy_hops" {
  type        = number
  default     = 1
  description = "Number of trusted reverse proxy hops appended to X-Forwarded-For (PASS23_TRUSTED_PROXY_HOPS)."
}

variable "extra_env_vars" {
  type        = map(string)
  default     = {}
  description = "Optional extra non-sensitive environment variables injected into the pass23-authd container."
}

variable "cpu" {
  type        = number
  default     = 256
  description = "Fargate task CPU units (for example, 256, 512, 1024)."
}

variable "memory" {
  type        = number
  default     = 512
  description = "Fargate task memory in MiB (for example, 512, 1024, 2048)."
}

variable "log_group_name" {
  type        = string
  default     = null
  description = "Optional CloudWatch Log Group name (defaults to /ecs/<name>)."
}

variable "log_retention_days" {
  type        = number
  default     = 30
  description = "CloudWatch Logs retention period in days."
}

variable "log_group_kms_key_id" {
  type        = string
  default     = null
  description = "Optional KMS key ARN for CloudWatch Log Group encryption."
}

variable "enable_ecr_pull" {
  type        = bool
  default     = false
  description = "Grant read-only Amazon ECR image pull permissions to the ECS execution role (useful when proxy_image or a mirrored authd_image lives in private ECR)."
}

variable "ecr_repository_arns" {
  type        = list(string)
  default     = []
  description = "Optional list of ECR repository ARNs to scope ECR image pull permissions when enable_ecr_pull = true."
}

variable "enable_proxy_container" {
  type        = bool
  default     = false
  description = "Include a companion reverse-proxy container (for example, NGINX, Traefik, Caddy, or Envoy) in the same Fargate task forwarding auth subrequests to 127.0.0.1:2323."
}

variable "proxy_container_name" {
  type        = string
  default     = "reverse-proxy"
  description = "Container name for the optional reverse-proxy container."
}

variable "proxy_image" {
  type        = string
  default     = null
  description = "Container image URI for the optional reverse-proxy container (required when enable_proxy_container = true)."
}

variable "proxy_port" {
  type        = number
  default     = 8080
  description = "TCP listening port exposed by the optional reverse-proxy container."
}

variable "proxy_env_vars" {
  type        = map(string)
  default     = {}
  description = "Optional environment variables passed to the reverse-proxy container."
}

variable "create_ecs_service" {
  type        = bool
  default     = false
  description = "Provision an ECS Fargate service and dedicated VPC security group alongside the task definition."
}

variable "cluster_arn" {
  type        = string
  default     = null
  description = "ECS Cluster ARN (required when create_ecs_service = true)."
}

variable "vpc_id" {
  type        = string
  default     = null
  description = "VPC ID where the ECS service security group is created (required when create_ecs_service = true)."
}

variable "subnet_ids" {
  type        = list(string)
  default     = []
  description = "Subnet IDs for the ECS service network configuration (required when create_ecs_service = true)."
}

variable "desired_count" {
  type        = number
  default     = 2
  description = "Desired number of Fargate tasks when create_ecs_service = true."
}

variable "assign_public_ip" {
  type        = bool
  default     = false
  description = "Assign a public IP to Fargate tasks (keep false in private subnets behind an ALB/NAT gateway)."
}

variable "target_group_arn" {
  type        = string
  default     = null
  description = "Optional ALB/NLB target group ARN attached to the ECS service."
}

variable "ingress_security_group_ids" {
  type        = list(string)
  default     = []
  description = "Optional list of source security group IDs (for example, your ALB security group) permitted to reach the task port."
}

variable "ingress_cidr_blocks" {
  type        = list(string)
  default     = []
  description = "Optional list of IPv4 CIDR blocks permitted to reach the task port."
}

variable "additional_security_group_ids" {
  type        = list(string)
  default     = []
  description = "Optional additional security group IDs attached to the ECS service ENIs."
}

variable "allow_all_egress" {
  type        = bool
  default     = false
  description = "Allow all outbound traffic from the ECS task security group (useful when enable_proxy_container = true and upstream services run on custom VPC ports). When false, egress is restricted to TCP 443."
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Tags applied to all created AWS resources."
}
