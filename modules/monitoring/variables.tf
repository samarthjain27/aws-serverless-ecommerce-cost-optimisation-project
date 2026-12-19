variable "name" { type = string }
variable "aws_region" { type = string }
variable "lambda_function_names" { type = list(string) }
variable "orders_queue_name" { type = string }