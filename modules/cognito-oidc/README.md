# AWS Cognito OIDC Identity Provider — 23Pass 3FA Login / CIAM

Provisions **23Pass** as an OpenID Connect (OIDC) Identity Provider on an **Amazon Cognito User Pool**, plus an optional Authorization Code User Pool App Client.

## What This Module Creates

1. **Cognito OIDC Identity Provider** (`aws_cognito_identity_provider`) configured with:
   - `provider_type = "OIDC"`
   - `oidc_issuer = "https://auth.23pass.com"`
   - `authorize_scopes = "openid profile pass23:assurance"`
   - `attributes_request_method = "GET"`
   - `attribute_mapping` pairing `username = "sub"` plus any custom Cognito schema attributes (for example, `custom:kyc_strength`, `custom:country`)
2. **Optional Cognito App Client** (`aws_cognito_user_pool_client`, toggled via `create_user_pool_client`) configured with Authorization Code flow (`code`), token revocation, and user-existence-error protection.

## Usage

```hcl
module "cognito_oidc" {
  source  = "23Step/23pass/aws//modules/cognito-oidc"
  version = "~> 1.0"

  user_pool_id              = var.cognito_user_pool_id
  aws_region                = "ap-southeast-2"
  cognito_domain_prefix     = "acme-au"
  pass23_oidc_client_id     = var.pass23_oidc_client_id
  pass23_oidc_client_secret = var.pass23_oidc_client_secret

  custom_attribute_mapping = {
    "custom:kyc_strength" = "kyc_strength"
    "custom:country"      = "country"
  }

  create_user_pool_client = true
  client_callback_urls    = ["https://app.acme.com.au/api/auth/callback/cognito"]
  client_logout_urls      = ["https://app.acme.com.au"]
}
```

## 23Pass Dashboard Setup

Register `module.cognito_oidc.cognito_callback_uri` (`https://<domain-prefix>.auth.<region>.amazoncognito.com/oauth2/idpresponse` or your custom Cognito domain `/oauth2/idpresponse`) in **23Pass Dashboard -> Login & OIDC -> AWS Cognito client -> Allowed Redirect URIs**.
