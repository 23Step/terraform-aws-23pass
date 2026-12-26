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

run "root_disabled_defaults" {
  command = apply

  assert {
    condition     = output.cognito_oidc == null
    error_message = "cognito_oidc output must be null when enable_cognito_oidc = false."
  }

  assert {
    condition     = output.site_guard_ecs == null
    error_message = "site_guard_ecs output must be null when enable_site_guard_ecs = false."
  }
}

run "root_both_modules_enabled" {
  command = apply

  variables {
    aws_region = "ap-southeast-2"

    enable_cognito_oidc               = true
    cognito_user_pool_id              = "ap-southeast-2_AbCdEfGhI"
    cognito_pass23_oidc_client_id     = "pass23_aws_client_test"
    cognito_pass23_oidc_client_secret = "pass23_aws_secret_test"
    cognito_domain_prefix             = "acme-au"
    cognito_create_user_pool_client   = true
    cognito_client_callback_urls      = ["https://app.acme.com.au/callback"]

    enable_site_guard_ecs = true
    ecs_name              = "acme-site-guard"
    ecs_pass23_site_key   = "pk_test_aws_root"
    ecs_pass23_secret_key = "sk_test_aws_root"
  }

  assert {
    condition     = output.cognito_oidc != null
    error_message = "cognito_oidc output must be populated when enable_cognito_oidc = true."
  }

  assert {
    condition     = output.cognito_oidc.cognito_callback_uri == "https://acme-au.auth.ap-southeast-2.amazoncognito.com/oauth2/idpresponse"
    error_message = "Root cognito_callback_uri must target Sydney ap-southeast-2 hosted UI."
  }

  assert {
    condition     = output.cognito_oidc.user_pool_client_id != null
    error_message = "Root cognito_oidc must expose user_pool_client_id when cognito_create_user_pool_client = true."
  }

  assert {
    condition     = output.site_guard_ecs != null
    error_message = "site_guard_ecs output must be populated when enable_site_guard_ecs = true."
  }

  assert {
    condition     = jsondecode(output.site_guard_ecs.authd_container_definition_json).readonlyRootFilesystem == true
    error_message = "authd_container_definition_json must enforce readonlyRootFilesystem = true."
  }
}
