# AWS Cognito OIDC Only Example

Minimal configuration connecting **23Pass** as an OIDC Identity Provider on an **Amazon Cognito User Pool** with an Authorization Code App Client.

```bash
terraform init
terraform apply \
  -var="cognito_user_pool_id=ap-southeast-2_XXXXXXXXX" \
  -var="cognito_domain_prefix=acme-au" \
  -var="pass23_oidc_client_id=<CLIENT_ID>" \
  -var="pass23_oidc_client_secret=<CLIENT_SECRET>"
```
