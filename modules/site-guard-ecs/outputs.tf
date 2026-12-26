output "task_definition_arn" {
  description = "ARN of the created ECS Fargate task definition."
  value       = aws_ecs_task_definition.site_guard.arn
}

output "service_arn" {
  description = "ARN of the created ECS service (null when create_ecs_service = false)."
  value       = var.create_ecs_service ? aws_ecs_service.site_guard[0].arn : null
}

output "secret_arn" {
  description = "ARN of the AWS Secrets Manager secret containing PASS23_SECRET_KEY."
  value       = local.secret_arn
}

output "execution_role_arn" {
  description = "ARN of the least-privilege ECS task execution IAM role."
  value       = aws_iam_role.execution.arn
}

output "task_role_arn" {
  description = "ARN of the ECS task IAM role."
  value       = aws_iam_role.task.arn
}

output "log_group_name" {
  description = "CloudWatch Log Group name used by the 23pass-authd container."
  value       = aws_cloudwatch_log_group.pass23.name
}

output "security_group_id" {
  description = "Security group ID created for the ECS service (null when create_ecs_service = false)."
  value       = var.create_ecs_service ? aws_security_group.site_guard[0].id : null
}

output "authd_container_definition_json" {
  description = "JSON-encoded container definition for pass23-authd so you can embed it directly as a sidecar inside an existing ECS task definition."
  value       = jsonencode(local.authd_container_definition)
}
