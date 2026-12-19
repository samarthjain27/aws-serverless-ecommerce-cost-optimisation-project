variable "name" { type = string }
variable "tags" { type = map(string) }
variable "aws_region" { type = string }
variable "api_endpoint" { type = string }
variable "cognito_user_pool_id" { type = string }
variable "cognito_app_client_id" { type = string }
