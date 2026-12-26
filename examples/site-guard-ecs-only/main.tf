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
  description = "AWS region (defaults to Sydney)."
}

variable "pass23_site_key" {
  type        = string
  description = "23Pass Site Guard public site key (pk_live_...)."
}

variable "existing_secret_arn" {
  type        = string
  description = "ARN of an existing AWS Secrets Manager secret containing PASS23_SECRET_KEY."
}

module "site_guard_ecs" {
  source = "../../modules/site-guard-ecs"

  name                = "acme-site-guard"
  aws_region          = var.aws_region
  pass23_site_key     = var.pass23_site_key
  existing_secret_arn = var.existing_secret_arn
}

output "task_definition_arn" {
  description = "ECS Fargate task definition ARN."
  value       = module.site_guard_ecs.task_definition_arn
}

output "authd_container_definition_json" {
  description = "Reusable JSON container definition for embedding 23pass-authd into existing ECS tasks."
  value       = module.site_guard_ecs.authd_container_definition_json
}
