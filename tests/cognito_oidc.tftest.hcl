mock_provider "aws" {}

variables {
  user_pool_id              = "ap-southeast-2_AbCdEfGhI"
  aws_region                = "ap-southeast-2"
  pass23_oidc_client_id     = "pass23_cognito_client_test"
  pass23_oidc_client_secret = "pass23_cognito_secret_test"
}

run "cognito_oidc_hosted_ui_and_client" {
  command = apply

  module {
    source = "./modules/cognito-oidc"
  }

  variables {
    cognito_domain_prefix = "acme-au"
    custom_attribute_mapping = {
      "custom:kyc_strength" = "kyc_strength"
      "custom:country"      = "country"
    }
    create_user_pool_client       = true
    additional_identity_providers = ["COGNITO"]
    client_callback_urls          = ["https://app.acme.com.au/api/auth/callback/cognito"]
    client_logout_urls            = ["https://app.acme.com.au/"]
  }

  assert {
    condition     = aws_cognito_identity_provider.pass23.provider_type == "OIDC"
    error_message = "Cognito identity provider type must be OIDC."
  }

  assert {
    condition     = aws_cognito_identity_provider.pass23.provider_details["oidc_issuer"] == "https://auth.23pass.com"
    error_message = "OIDC issuer must default to https://auth.23pass.com."
  }

  assert {
    condition     = aws_cognito_identity_provider.pass23.provider_details["authorize_scopes"] == "openid profile pass23:assurance"
    error_message = "OIDC authorize_scopes must include pass23:assurance."
  }

  assert {
    condition     = aws_cognito_identity_provider.pass23.attribute_mapping["username"] == "sub"
    error_message = "Cognito username attribute must map to OIDC sub claim."
  }

  assert {
    condition     = aws_cognito_identity_provider.pass23.attribute_mapping["custom:kyc_strength"] == "kyc_strength"
    error_message = "Custom attribute mapping must merge custom:kyc_strength."
  }

  assert {
    condition     = output.cognito_callback_uri == "https://acme-au.auth.ap-southeast-2.amazoncognito.com/oauth2/idpresponse"
    error_message = "Hosted UI callback URI must match domain prefix and aws_region."
  }

  assert {
    condition     = length(aws_cognito_user_pool_client.pass23) == 1
    error_message = "User Pool App Client must be created when create_user_pool_client = true."
  }

  assert {
    condition     = contains(aws_cognito_user_pool_client.pass23[0].allowed_oauth_flows, "code") && length(aws_cognito_user_pool_client.pass23[0].allowed_oauth_flows) == 1
    error_message = "App Client must enforce Authorization Code flow only."
  }

  assert {
    condition     = aws_cognito_user_pool_client.pass23[0].prevent_user_existence_errors == "ENABLED"
    error_message = "App Client must enable prevent_user_existence_errors."
  }

  assert {
    condition     = aws_cognito_user_pool_client.pass23[0].enable_token_revocation == true
    error_message = "App Client must enable token revocation."
  }

  assert {
    condition     = contains(aws_cognito_user_pool_client.pass23[0].supported_identity_providers, "23Pass") && contains(aws_cognito_user_pool_client.pass23[0].supported_identity_providers, "COGNITO")
    error_message = "App Client must include both 23Pass and additional_identity_providers."
  }
}

run "cognito_oidc_custom_domain_overrides_prefix" {
  command = apply

  module {
    source = "./modules/cognito-oidc"
  }

  variables {
    cognito_domain_prefix   = "acme-au"
    cognito_custom_domain   = "https://auth.acme.com.au/"
    create_user_pool_client = false
  }

  assert {
    condition     = output.cognito_callback_uri == "https://auth.acme.com.au/oauth2/idpresponse"
    error_message = "cognito_custom_domain must override cognito_domain_prefix and normalize slashes/scheme."
  }

  assert {
    condition     = output.user_pool_client_id == null && length(aws_cognito_user_pool_client.pass23) == 0
    error_message = "App Client must not be created when create_user_pool_client = false."
  }
}

run "rejects_invalid_aws_region" {
  command = plan

  module {
    source = "./modules/cognito-oidc"
  }

  variables {
    aws_region = "sydney-1"
  }

  expect_failures = [var.aws_region]
}

run "rejects_http_auth_origin" {
  command = plan

  module {
    source = "./modules/cognito-oidc"
  }

  variables {
    pass23_auth_origin = "http://auth.23pass.com"
  }

  expect_failures = [var.pass23_auth_origin]
}

run "rejects_invalid_attributes_request_method" {
  command = plan

  module {
    source = "./modules/cognito-oidc"
  }

  variables {
    attributes_request_method = "PUT"
  }

  expect_failures = [var.attributes_request_method]
}

run "rejects_client_without_callback_urls" {
  command = plan

  module {
    source = "./modules/cognito-oidc"
  }

  variables {
    create_user_pool_client = true
    client_callback_urls    = []
  }

  expect_failures = [aws_cognito_user_pool_client.pass23]
}
