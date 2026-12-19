variable "aws_region" {
  description = "AWS region for the application resources."
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {
  description = "Short lowercase project prefix used in resource names."
  type        = string
  default     = "nova-store"
  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,19}$", var.project_name))
    error_message = "project_name must be 3-20 characters, start with a letter, and contain only lowercase letters, numbers, or hyphens."
  }
}

variable "environment" {
  description = "Deployment environment label."
  type        = string
  default     = "dev"
}

variable "frontend_allowed_origin" {
  description = "Browser origin allowed by API CORS. Use * only for a temporary development setup."
  type        = string
  default     = "*"
}

variable "lambda_log_retention_days" {
  description = "CloudWatch log retention for Lambda functions."
  type        = number
  default     = 14
}
