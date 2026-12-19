locals {
  name = "${var.project_name}-${var.environment}"
  tags = {
    Application = "Nova Serverless E-Commerce"
  }
}

module "authentication" {
  source = "./modules/authentication"
  name   = local.name
  tags   = local.tags
}

module "database" {
  source = "./modules/database"
  name   = local.name
  tags   = local.tags
}

module "messaging" {
  source             = "./modules/messaging"
  name               = local.name
  log_retention_days = var.lambda_log_retention_days
}

module "compute" {
  source             = "./modules/compute"
  name               = local.name
  tags               = local.tags
  log_retention_days = var.lambda_log_retention_days

  products_table_name = module.database.products_table_name
  products_table_arn  = module.database.products_table_arn
  cart_table_name     = module.database.cart_table_name
  cart_table_arn      = module.database.cart_table_arn
  orders_table_name   = module.database.orders_table_name
  orders_table_arn    = module.database.orders_table_arn

  orders_queue_arn = module.messaging.orders_queue_arn
  orders_queue_url = module.messaging.orders_queue_url
  event_bus_arn    = module.messaging.event_bus_arn
  event_bus_name   = module.messaging.event_bus_name
}

module "api" {
  source                  = "./modules/api"
  name                    = local.name
  aws_region              = var.aws_region
  frontend_allowed_origin = var.frontend_allowed_origin
  log_retention_days      = var.lambda_log_retention_days
  cognito_user_pool_id    = module.authentication.user_pool_id
  cognito_app_client_id   = module.authentication.app_client_id
  products_lambda_arn     = module.compute.products_lambda_arn
  cart_lambda_arn         = module.compute.cart_lambda_arn
  orders_lambda_arn       = module.compute.orders_lambda_arn
  tags                    = local.tags
}

module "frontend" {
  source                = "./modules/frontend"
  name                  = local.name
  tags                  = local.tags
  aws_region            = var.aws_region
  api_endpoint          = module.api.api_endpoint
  cognito_user_pool_id  = module.authentication.user_pool_id
  cognito_app_client_id = module.authentication.app_client_id

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
  }
}

module "monitoring" {
  source                = "./modules/monitoring"
  name                  = local.name
  aws_region            = var.aws_region
  lambda_function_names = module.compute.lambda_function_names
  orders_queue_name     = "${local.name}-orders-queue"
}

module "audit" {
  source = "./modules/audit"
  name   = local.name
}
