output "identity_provider_name" {
  description = "Name of the registered AWS Cognito OIDC Identity Provider."
  value       = aws_cognito_identity_provider.pass23.provider_name
}

output "cognito_callback_uri" {
  description = "Cognito /oauth2/idpresponse URI to register in 23Pass Dashboard -> Login & OIDC -> Allowed Redirect URIs (null when neither cognito_domain_prefix nor cognito_custom_domain is provided)."
  value       = local.cognito_callback_uri
}

output "user_pool_client_id" {
  description = "ID of the created Cognito User Pool App Client (null when create_user_pool_client = false)."
  value       = var.create_user_pool_client ? aws_cognito_user_pool_client.pass23[0].id : null
}

output "pass23_setup_summary" {
  description = "Summary of AWS Cognito OIDC configuration and callback details to confirm in the 23Pass Dashboard."
  value = {
    provider_preset        = "cognito"
    user_pool_id           = var.user_pool_id
    identity_provider_name = aws_cognito_identity_provider.pass23.provider_name
    cognito_callback_uri   = local.cognito_callback_uri
    user_pool_client_id    = var.create_user_pool_client ? aws_cognito_user_pool_client.pass23[0].id : null
    oidc_issuer            = local.auth_origin
    authorize_scopes       = var.authorize_scopes
    attribute_mapping      = local.attribute_mapping
  }
}
