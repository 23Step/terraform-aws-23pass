mock_provider "aws" {
  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::123456789012:role/mock-role"
    }
  }
  mock_resource "aws_secretsmanager_secret" {
    defaults = {
      arn = "arn:aws:secretsmanager:ap-southeast-2:123456789012:secret:mock-secret-AbCdEf"
    }
  }
  mock_resource "aws_cloudwatch_log_group" {
    defaults = {
      arn = "arn:aws:logs:ap-southeast-2:123456789012:log-group:/ecs/mock"
    }
  }
  mock_resource "aws_ecs_task_definition" {
    defaults = {
      arn = "arn:aws:ecs:ap-southeast-2:123456789012:task-definition/mock:1"
    }
  }
}

variables {
  name            = "acme-site-guard"
  aws_region      = "ap-southeast-2"
  pass23_site_key = "pk_test_aws_ecs"
}

run "site_guard_ecs_defaults_and_least_privilege" {
  command = apply

  module {
    source = "./modules/site-guard-ecs"
  }

  variables {
    pass23_secret_key = "sk_test_aws_ecs_secret"
  }

  assert {
    condition     = length(aws_secretsmanager_secret.pass23) == 1 && length(aws_secretsmanager_secret_version.pass23) == 1
    error_message = "Managed Secrets Manager secret and version must be created when existing_secret_arn is null."
  }

  assert {
    condition = anytrue([
      for stmt in jsondecode(aws_iam_role_policy.execution.policy).Statement :
      stmt.Sid == "ReadPass23Secret" &&
      stmt.Effect == "Allow" &&
      stmt.Action == ["secretsmanager:GetSecretValue"] &&
      stmt.Resource == [output.secret_arn] &&
      !contains(stmt.Resource, "*")
    ])
    error_message = "Execution IAM policy must scope secretsmanager:GetSecretValue strictly to the single secret ARN with zero wildcards."
  }

  assert {
    condition     = jsondecode(output.authd_container_definition_json).name == "pass23-authd"
    error_message = "Reusable container definition must be named pass23-authd."
  }

  assert {
    condition     = jsondecode(output.authd_container_definition_json).readonlyRootFilesystem == true
    error_message = "pass23-authd container must enforce readonlyRootFilesystem = true."
  }

  assert {
    condition = anytrue([
      for env in jsondecode(output.authd_container_definition_json).environment :
      env.name == "PASS23_TRUSTED_GEO_PROVIDER" && env.value == "cloudfront"
    ])
    error_message = "PASS23_TRUSTED_GEO_PROVIDER must default to cloudfront."
  }

  assert {
    condition = anytrue([
      for env in jsondecode(output.authd_container_definition_json).environment :
      env.name == "PASS23_LOCK_PROXY_MODE" && env.value == "true"
    ])
    error_message = "PASS23_LOCK_PROXY_MODE must be locked to true."
  }

  assert {
    condition = !anytrue([
      for env in jsondecode(output.authd_container_definition_json).environment :
      env.name == "PASS23_SECRET_KEY"
    ])
    error_message = "PASS23_SECRET_KEY must never appear in plaintext container environment."
  }

  assert {
    condition = anytrue([
      for sec in jsondecode(output.authd_container_definition_json).secrets :
      sec.name == "PASS23_SECRET_KEY" && sec.valueFrom == output.secret_arn
    ])
    error_message = "PASS23_SECRET_KEY must be injected via Secrets Manager secrets.valueFrom."
  }

  assert {
    condition     = output.service_arn == null && output.security_group_id == null
    error_message = "ECS service and security group must not be created when create_ecs_service = false."
  }
}

run "site_guard_ecs_byo_secret_sidecar_and_service" {
  command = apply

  module {
    source = "./modules/site-guard-ecs"
  }

  variables {
    existing_secret_arn        = "arn:aws:secretsmanager:ap-southeast-2:123456789012:secret:23pass/prod-AbCdEf"
    kms_key_id                 = "arn:aws:kms:ap-southeast-2:123456789012:key/12345678-1234-1234-1234-123456789012"
    enable_proxy_container     = true
    proxy_image                = "123456789012.dkr.ecr.ap-southeast-2.amazonaws.com/acme-nginx:1.2.3"
    proxy_port                 = 8080
    enable_ecr_pull            = true
    ecr_repository_arns        = ["arn:aws:ecr:ap-southeast-2:123456789012:repository/acme-nginx"]
    create_ecs_service         = true
    cluster_arn                = "arn:aws:ecs:ap-southeast-2:123456789012:cluster/prod"
    vpc_id                     = "vpc-0123456789abcdef0"
    subnet_ids                 = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1"]
    ingress_security_group_ids = ["sg-0123456789abcdef0"]
    allow_all_egress           = false
  }

  assert {
    condition     = length(aws_secretsmanager_secret.pass23) == 0 && output.secret_arn == "arn:aws:secretsmanager:ap-southeast-2:123456789012:secret:23pass/prod-AbCdEf"
    error_message = "BYO existing_secret_arn must skip creating a new Secrets Manager secret."
  }

  assert {
    condition = anytrue([
      for stmt in jsondecode(aws_iam_role_policy.execution.policy).Statement :
      stmt.Sid == "DecryptSecretKms" && stmt.Resource == ["arn:aws:kms:ap-southeast-2:123456789012:key/12345678-1234-1234-1234-123456789012"]
    ])
    error_message = "KMS decrypt permission must be scoped strictly to var.kms_key_id."
  }

  assert {
    condition     = length(jsondecode(aws_ecs_task_definition.site_guard.container_definitions)) == 2
    error_message = "Task definition must include both pass23-authd and reverse-proxy when enable_proxy_container = true."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.site_guard.container_definitions)[1].dependsOn[0].containerName == "pass23-authd" && jsondecode(aws_ecs_task_definition.site_guard.container_definitions)[1].dependsOn[0].condition == "HEALTHY"
    error_message = "Reverse proxy container must wait for pass23-authd HEALTHY status."
  }

  assert {
    condition     = length(aws_ecs_service.site_guard) == 1 && length(aws_security_group.site_guard) == 1
    error_message = "ECS service and dedicated security group must be created when create_ecs_service = true."
  }

  assert {
    condition     = aws_vpc_security_group_ingress_rule.from_security_groups["sg-0123456789abcdef0"].from_port == 8080
    error_message = "Security group ingress must target proxy_port (8080) when enable_proxy_container = true."
  }

  assert {
    condition     = length(aws_vpc_security_group_egress_rule.https_egress) == 1 && length(aws_vpc_security_group_egress_rule.all_egress) == 0
    error_message = "Default security group egress must be restricted to TCP 443."
  }
}

run "rejects_invalid_geo_provider" {
  command = plan

  module {
    source = "./modules/site-guard-ecs"
  }

  variables {
    trusted_geo_provider = "invalid_cdn"
  }

  expect_failures = [var.trusted_geo_provider]
}

run "rejects_invalid_proxy_type" {
  command = plan

  module {
    source = "./modules/site-guard-ecs"
  }

  variables {
    proxy_type = "haproxy"
  }

  expect_failures = [var.proxy_type]
}

run "rejects_proxy_container_without_image" {
  command = plan

  module {
    source = "./modules/site-guard-ecs"
  }

  variables {
    enable_proxy_container = true
    proxy_image            = null
  }

  expect_failures = [aws_ecs_task_definition.site_guard]
}

run "rejects_ecs_service_without_vpc_id" {
  command = plan

  module {
    source = "./modules/site-guard-ecs"
  }

  variables {
    create_ecs_service = true
    cluster_arn        = "arn:aws:ecs:ap-southeast-2:123456789012:cluster/prod"
    vpc_id             = null
    subnet_ids         = ["subnet-0123456789abcdef0"]
  }

  expect_failures = [aws_security_group.site_guard]
}

run "rejects_ecs_service_without_subnets" {
  command = plan

  module {
    source = "./modules/site-guard-ecs"
  }

  variables {
    create_ecs_service = true
    cluster_arn        = "arn:aws:ecs:ap-southeast-2:123456789012:cluster/prod"
    vpc_id             = "vpc-0123456789abcdef0"
    subnet_ids         = []
  }

  expect_failures = [aws_ecs_service.site_guard]
}
