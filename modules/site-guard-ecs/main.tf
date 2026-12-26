locals {
  auth_origin = trimsuffix(trimspace(var.pass23_auth_origin), "/")
  secret_arn  = var.existing_secret_arn != null ? var.existing_secret_arn : aws_secretsmanager_secret.pass23[0].arn
  log_group   = coalesce(var.log_group_name, "/ecs/${var.name}")
  target_port = var.enable_proxy_container ? var.proxy_port : var.authd_port
  target_name = var.enable_proxy_container ? var.proxy_container_name : "pass23-authd"

  authd_env_map = merge(
    {
      PORT                        = tostring(var.authd_port)
      PASS23_SITE_KEY             = var.pass23_site_key
      PASS23_AUTH_ORIGIN          = local.auth_origin
      PASS23_TRUSTED_GEO_PROVIDER = var.trusted_geo_provider
      PASS23_PROXY_TYPE           = var.proxy_type
      PASS23_PROXY_MODE           = var.proxy_mode
      PASS23_LOCK_PROXY_MODE      = "true"
      PASS23_TRUSTED_PROXY_HOPS   = tostring(var.trusted_proxy_hops)
    },
    var.extra_env_vars,
  )

  authd_container_definition = {
    name                   = "pass23-authd"
    image                  = var.authd_image
    essential              = true
    readonlyRootFilesystem = true
    portMappings = [
      {
        containerPort = var.authd_port
        hostPort      = var.authd_port
        protocol      = "tcp"
      }
    ]
    environment = [
      for k in sort(keys(local.authd_env_map)) : {
        name  = k
        value = local.authd_env_map[k]
      }
    ]
    secrets = [
      {
        name      = "PASS23_SECRET_KEY"
        valueFrom = local.secret_arn
      }
    ]
    healthCheck = {
      command     = ["CMD-SHELL", "node -e \"fetch('http://127.0.0.1:${var.authd_port}/readyz').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))\""]
      interval    = 15
      timeout     = 5
      retries     = 3
      startPeriod = 20
    }
    logConfiguration = {
      logDriver = "awslogs"
      options = {
        "awslogs-group"         = aws_cloudwatch_log_group.pass23.name
        "awslogs-region"        = var.aws_region
        "awslogs-stream-prefix" = "pass23-authd"
      }
    }
  }

  proxy_container_definition = {
    name      = var.proxy_container_name
    image     = coalesce(var.proxy_image, "nginx:1.27-alpine")
    essential = true
    portMappings = [
      {
        containerPort = var.proxy_port
        hostPort      = var.proxy_port
        protocol      = "tcp"
      }
    ]
    dependsOn = [
      {
        containerName = "pass23-authd"
        condition     = "HEALTHY"
      }
    ]
    environment = [
      for k in sort(keys(var.proxy_env_vars)) : {
        name  = k
        value = var.proxy_env_vars[k]
      }
    ]
    logConfiguration = {
      logDriver = "awslogs"
      options = {
        "awslogs-group"         = aws_cloudwatch_log_group.pass23.name
        "awslogs-region"        = var.aws_region
        "awslogs-stream-prefix" = var.proxy_container_name
      }
    }
  }

  execution_policy_statements = concat(
    [
      {
        Sid      = "ReadPass23Secret"
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue"]
        Resource = [local.secret_arn]
      },
      {
        Sid    = "WriteCloudWatchLogs"
        Effect = "Allow"
        Action = [
          "logs:CreateLogStream",
          "logs:PutLogEvents",
        ]
        Resource = ["${aws_cloudwatch_log_group.pass23.arn}:*"]
      },
    ],
    var.kms_key_id != null ? [
      {
        Sid      = "DecryptSecretKms"
        Effect   = "Allow"
        Action   = ["kms:Decrypt"]
        Resource = [var.kms_key_id]
      }
    ] : [],
    var.enable_ecr_pull ? [
      {
        Sid      = "EcrAuthToken"
        Effect   = "Allow"
        Action   = ["ecr:GetAuthorizationToken"]
        Resource = ["*"]
      },
      {
        Sid    = "EcrPullImages"
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage",
        ]
        Resource = length(var.ecr_repository_arns) > 0 ? var.ecr_repository_arns : ["*"]
      }
    ] : [],
  )

  ecs_assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_secretsmanager_secret" "pass23" {
  count = var.existing_secret_arn == null ? 1 : 0

  name                    = coalesce(var.secret_name, "${var.name}/pass23-secret-key")
  description             = "23Pass Site Guard PASS23_SECRET_KEY for ${var.name}."
  kms_key_id              = var.kms_key_id
  recovery_window_in_days = var.secret_recovery_window_in_days
  tags                    = var.tags
}

resource "aws_secretsmanager_secret_version" "pass23" {
  count = var.existing_secret_arn == null && var.pass23_secret_key != null ? 1 : 0

  secret_id     = aws_secretsmanager_secret.pass23[0].id
  secret_string = var.pass23_secret_key
}

resource "aws_cloudwatch_log_group" "pass23" {
  name              = local.log_group
  retention_in_days = var.log_retention_days
  kms_key_id        = var.log_group_kms_key_id
  tags              = var.tags
}

resource "aws_iam_role" "execution" {
  name_prefix        = "${substr(var.name, 0, min(length(var.name), 28))}-exec-"
  assume_role_policy = local.ecs_assume_role_policy
  tags               = var.tags
}

resource "aws_iam_role_policy" "execution" {
  name = "${var.name}-execution"
  role = aws_iam_role.execution.id
  policy = jsonencode({
    Version   = "2012-10-17"
    Statement = local.execution_policy_statements
  })
}

resource "aws_iam_role" "task" {
  name_prefix        = "${substr(var.name, 0, min(length(var.name), 28))}-task-"
  assume_role_policy = local.ecs_assume_role_policy
  tags               = var.tags
}

resource "aws_ecs_task_definition" "site_guard" {
  family                   = var.name
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = tostring(var.cpu)
  memory                   = tostring(var.memory)
  execution_role_arn       = aws_iam_role.execution.arn
  task_role_arn            = aws_iam_role.task.arn

  container_definitions = (
    var.enable_proxy_container
    ? jsonencode([local.authd_container_definition, local.proxy_container_definition])
    : jsonencode([local.authd_container_definition])
  )

  tags = var.tags

  lifecycle {
    precondition {
      condition     = !var.enable_proxy_container ? true : (var.proxy_image != null ? length(trimspace(var.proxy_image)) > 0 : false)
      error_message = "proxy_image must be provided when enable_proxy_container = true."
    }
  }
}

resource "aws_security_group" "site_guard" {
  count = var.create_ecs_service ? 1 : 0

  name_prefix = "${substr(var.name, 0, min(length(var.name), 28))}-sg-"
  description = "Security group for 23Pass Site Guard ECS Fargate service (${var.name})."
  vpc_id      = var.vpc_id
  tags        = var.tags

  lifecycle {
    precondition {
      condition     = var.vpc_id != null ? length(trimspace(var.vpc_id)) > 0 : false
      error_message = "vpc_id must be provided when create_ecs_service = true."
    }
  }
}

resource "aws_vpc_security_group_ingress_rule" "from_security_groups" {
  for_each = var.create_ecs_service ? toset(var.ingress_security_group_ids) : toset([])

  security_group_id            = aws_security_group.site_guard[0].id
  description                  = "Allow traffic from authorized security group to ${local.target_name}."
  ip_protocol                  = "tcp"
  from_port                    = local.target_port
  to_port                      = local.target_port
  referenced_security_group_id = each.value
}

resource "aws_vpc_security_group_ingress_rule" "from_cidrs" {
  for_each = var.create_ecs_service ? toset(var.ingress_cidr_blocks) : toset([])

  security_group_id = aws_security_group.site_guard[0].id
  description       = "Allow traffic from authorized CIDR block to ${local.target_name}."
  ip_protocol       = "tcp"
  from_port         = local.target_port
  to_port           = local.target_port
  cidr_ipv4         = each.value
}

resource "aws_vpc_security_group_egress_rule" "https_egress" {
  count = var.create_ecs_service && !var.allow_all_egress ? 1 : 0

  security_group_id = aws_security_group.site_guard[0].id
  description       = "Allow outbound HTTPS to auth.23pass.com, AWS Secrets Manager, and CloudWatch Logs."
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_egress_rule" "all_egress" {
  count = var.create_ecs_service && var.allow_all_egress ? 1 : 0

  security_group_id = aws_security_group.site_guard[0].id
  description       = "Allow outbound traffic to upstream VPC services and 23Pass control plane."
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_ecs_service" "site_guard" {
  count = var.create_ecs_service ? 1 : 0

  name            = var.name
  cluster         = var.cluster_arn
  task_definition = aws_ecs_task_definition.site_guard.arn
  desired_count   = var.desired_count
  launch_type     = "FARGATE"

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  network_configuration {
    subnets          = var.subnet_ids
    security_groups  = concat([aws_security_group.site_guard[0].id], var.additional_security_group_ids)
    assign_public_ip = var.assign_public_ip
  }

  dynamic "load_balancer" {
    for_each = var.target_group_arn != null ? [var.target_group_arn] : []
    content {
      target_group_arn = load_balancer.value
      container_name   = local.target_name
      container_port   = local.target_port
    }
  }

  tags = var.tags

  lifecycle {
    precondition {
      condition     = (var.cluster_arn != null ? length(trimspace(var.cluster_arn)) > 0 : false) && length(var.subnet_ids) > 0
      error_message = "cluster_arn and at least one subnet_id must be provided when create_ecs_service = true."
    }
  }
}
