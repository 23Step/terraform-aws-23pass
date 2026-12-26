variable "aws_region" {
  type        = string
  default     = "ap-southeast-2"
  description = "AWS region (defaults to Sydney)."
}

variable "cognito_user_pool_id" {
  type        = string
  description = "Target Amazon Cognito User Pool ID."
}

variable "cognito_domain_prefix" {
  type        = string
  description = "Amazon Cognito Hosted UI domain prefix."
}

variable "pass23_oidc_client_id" {
  type        = string
  description = "23Pass OIDC 3FA Provider client_id (AWS Cognito preset)."
}

variable "pass23_oidc_client_secret" {
  type        = string
  sensitive   = true
  description = "23Pass OIDC 3FA Provider client_secret."
}

variable "pass23_site_key" {
  type        = string
  description = "23Pass Site Guard public site key (pk_live_...)."
}

variable "existing_secret_arn" {
  type        = string
  description = "ARN of an existing AWS Secrets Manager secret storing PASS23_SECRET_KEY."
}

variable "ecs_cluster_arn" {
  type        = string
  description = "Target Amazon ECS Cluster ARN."
}

variable "vpc_id" {
  type        = string
  description = "Target VPC ID."
}

variable "private_subnet_ids" {
  type        = list(string)
  description = "Private subnet IDs for Fargate tasks."
}

variable "alb_target_group_arn" {
  type        = string
  description = "ALB target group ARN forwarding traffic to the Site Guard proxy."
}

variable "alb_security_group_id" {
  type        = string
  description = "ALB security group ID permitted to reach the Site Guard proxy port."
}

variable "proxy_image" {
  type        = string
  description = "Customer NGINX/Envoy reverse-proxy container image forwarding auth subrequests to 127.0.0.1:2323."
}
