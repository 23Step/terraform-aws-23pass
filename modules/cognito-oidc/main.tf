locals {
  auth_origin       = trimsuffix(trimspace(var.pass23_auth_origin), "/")
  has_custom_domain = var.cognito_custom_domain != null ? length(trimspace(var.cognito_custom_domain)) > 0 : false
  has_domain_prefix = var.cognito_domain_prefix != null ? length(trimspace(var.cognito_domain_prefix)) > 0 : false

  cognito_callback_uri = (
    local.has_custom_domain
    ? "https://${trimsuffix(trimprefix(trimspace(var.cognito_custom_domain), "https://"), "/")}/oauth2/idpresponse"
    : (
      local.has_domain_prefix
      ? "https://${trimspace(var.cognito_domain_prefix)}.auth.${var.aws_region}.amazoncognito.com/oauth2/idpresponse"
      : null
    )
  )

  attribute_mapping = merge(
    {
      username = "sub"
    },
    var.custom_attribute_mapping,
  )
}

resource "aws_cognito_identity_provider" "pass23" {
  user_pool_id  = var.user_pool_id
  provider_name = var.provider_name
  provider_type = "OIDC"

  provider_details = {
    client_id                 = var.pass23_oidc_client_id
    client_secret             = var.pass23_oidc_client_secret
    oidc_issuer               = local.auth_origin
    authorize_scopes          = var.authorize_scopes
    attributes_request_method = var.attributes_request_method
  }

  attribute_mapping = local.attribute_mapping
}

resource "aws_cognito_user_pool_client" "pass23" {
  count = var.create_user_pool_client ? 1 : 0

  name                                 = var.user_pool_client_name
  user_pool_id                         = var.user_pool_id
  generate_secret                      = var.generate_client_secret
  supported_identity_providers         = concat([aws_cognito_identity_provider.pass23.provider_name], var.additional_identity_providers)
  allowed_oauth_flows_user_pool_client = true
  allowed_oauth_flows                  = ["code"]
  allowed_oauth_scopes                 = var.client_oauth_scopes
  callback_urls                        = var.client_callback_urls
  logout_urls                          = length(var.client_logout_urls) > 0 ? var.client_logout_urls : null
  prevent_user_existence_errors        = "ENABLED"
  enable_token_revocation              = true
  explicit_auth_flows                  = ["ALLOW_REFRESH_TOKEN_AUTH"]

  lifecycle {
    precondition {
      condition     = length(var.client_callback_urls) > 0
      error_message = "client_callback_urls must contain at least one callback URL when create_user_pool_client = true."
    }
  }
}
