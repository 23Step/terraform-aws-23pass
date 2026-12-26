variable "user_pool_id" {
  type        = string
  nullable    = false
  description = "Target Amazon Cognito User Pool ID (for example, ap-southeast-2_AbCdEfGhI)."

  validation {
    condition     = length(trimspace(var.user_pool_id)) > 0
    error_message = "user_pool_id must be a non-empty string."
  }
}

variable "aws_region" {
  type        = string
  default     = "ap-southeast-2"
  description = "AWS region hosting the Cognito User Pool (defaults to ap-southeast-2 Sydney). Used to derive cognito_callback_uri when cognito_domain_prefix is set."

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]+$", var.aws_region))
    error_message = "aws_region must be a valid AWS region identifier (for example, ap-southeast-2)."
  }
}

variable "provider_name" {
  type        = string
  default     = "23Pass"
  description = "Identity provider name registered on the Cognito User Pool."

  validation {
    condition     = can(regex("^[a-zA-Z0-9._-]{1,32}$", var.provider_name))
    error_message = "provider_name must be 1-32 characters containing letters, numbers, dots, underscores, or hyphens."
  }
}

variable "pass23_oidc_client_id" {
  type        = string
  nullable    = false
  description = "23Pass OIDC 3FA Provider client_id (created in 23Pass Dashboard -> Login & OIDC -> AWS Cognito preset)."

  validation {
    condition     = length(trimspace(var.pass23_oidc_client_id)) > 0
    error_message = "pass23_oidc_client_id must be a non-empty string."
  }
}

variable "pass23_oidc_client_secret" {
  type        = string
  nullable    = false
  sensitive   = true
  description = "23Pass OIDC 3FA Provider client_secret."

  validation {
    condition     = length(trimspace(var.pass23_oidc_client_secret)) > 0
    error_message = "pass23_oidc_client_secret must be a non-empty string."
  }
}

variable "pass23_auth_origin" {
  type        = string
  default     = "https://auth.23pass.com"
  description = "Base OIDC issuer URL of 23Pass."

  validation {
    condition     = startswith(trimspace(var.pass23_auth_origin), "https://")
    error_message = "pass23_auth_origin must use HTTPS."
  }
}

variable "authorize_scopes" {
  type        = string
  default     = "openid profile pass23:assurance"
  description = "Space-delimited OIDC scopes requested from 23Pass during Cognito federated sign-in."
}

variable "attributes_request_method" {
  type        = string
  default     = "GET"
  description = "HTTP method Cognito uses to fetch 23Pass OIDC UserInfo claims (\"GET\" or \"POST\")."

  validation {
    condition     = contains(["GET", "POST"], var.attributes_request_method)
    error_message = "attributes_request_method must be \"GET\" or \"POST\"."
  }
}

variable "custom_attribute_mapping" {
  type        = map(string)
  default     = {}
  description = "Optional Cognito User Pool attribute mappings merged with { username = \"sub\" } (for example, { \"custom:kyc_strength\" = \"kyc_strength\", \"custom:country\" = \"country\" })."
}

variable "cognito_domain_prefix" {
  type        = string
  default     = null
  description = "Optional Cognito Hosted UI domain prefix used to compute cognito_callback_uri (https://<prefix>.auth.<aws_region>.amazoncognito.com/oauth2/idpresponse)."
}

variable "cognito_custom_domain" {
  type        = string
  default     = null
  description = "Optional Cognito custom domain (for example, auth.example.com.au). Overrides cognito_domain_prefix when computing cognito_callback_uri."
}

variable "create_user_pool_client" {
  type        = bool
  default     = false
  description = "Create an AWS Cognito User Pool App Client wired to the 23Pass OIDC Identity Provider with Authorization Code flow."
}

variable "user_pool_client_name" {
  type        = string
  default     = "23pass-web-client"
  description = "Name of the optional Cognito User Pool App Client."
}

variable "generate_client_secret" {
  type        = bool
  default     = false
  description = "Whether the optional Cognito App Client generates a client secret (false for public SPA/mobile PKCE clients, true for confidential web backends)."
}

variable "additional_identity_providers" {
  type        = list(string)
  default     = []
  description = "Optional additional identity providers enabled on the created Cognito App Client (for example, [\"COGNITO\"])."
}

variable "client_oauth_scopes" {
  type        = list(string)
  default     = ["openid", "profile", "email"]
  description = "OAuth scopes permitted on the optional Cognito App Client."
}

variable "client_callback_urls" {
  type        = list(string)
  default     = []
  description = "Allowed OAuth callback URLs for the optional Cognito App Client (required when create_user_pool_client = true)."
}

variable "client_logout_urls" {
  type        = list(string)
  default     = []
  description = "Optional allowed sign-out redirect URLs for the optional Cognito App Client."
}
