terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.50.0, < 7.0.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

variable "aws_region" {
  type        = string
  default     = "ap-southeast-2"
  description = "AWS region hosting the Cognito User Pool."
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

module "cognito_oidc" {
  source = "../../modules/cognito-oidc"

  user_pool_id              = var.cognito_user_pool_id
  aws_region                = var.aws_region
  cognito_domain_prefix     = var.cognito_domain_prefix
  pass23_oidc_client_id     = var.pass23_oidc_client_id
  pass23_oidc_client_secret = var.pass23_oidc_client_secret
  create_user_pool_client   = true
  client_callback_urls      = ["https://app.example.com.au/api/auth/callback/cognito"]
}

output "pass23_setup_summary" {
  description = "Register cognito_callback_uri in 23Pass Dashboard -> Login & OIDC."
  value       = module.cognito_oidc.pass23_setup_summary
}
