resource "aws_apigatewayv2_api" "store" {
  name          = "${var.name}-api"
  protocol_type = "HTTP"
  cors_configuration {
    allow_origins = [var.frontend_allowed_origin]
    allow_methods = ["GET", "POST", "PUT", "DELETE", "OPTIONS"]
    allow_headers = ["authorization", "content-type"]
    max_age       = 300
  }
  tags = var.tags
}

resource "aws_apigatewayv2_authorizer" "cognito" {
  api_id           = aws_apigatewayv2_api.store.id
  name             = "${var.name}-cognito-jwt"
  authorizer_type  = "JWT"
  identity_sources = ["$request.header.Authorization"]
  jwt_configuration {
    audience = [var.cognito_app_client_id]
    issuer   = "https://cognito-idp.${var.aws_region}.amazonaws.com/${var.cognito_user_pool_id}"
  }
}



locals {
  api_functions = {
    products = {
      lambda_arn = var.products_lambda_arn
      method     = "GET"
      path       = "/products"
      auth       = false
    }

    cart_get = {
      lambda_arn = var.cart_lambda_arn
      method     = "GET"
      path       = "/cart"
      auth       = true
    }

    cart_post = {
      lambda_arn = var.cart_lambda_arn
      method     = "POST"
      path       = "/cart"
      auth       = true
    }

    cart_delete = {
      lambda_arn = var.cart_lambda_arn
      method     = "DELETE"
      path       = "/cart"
      auth       = true
    }

    orders_get = {
      lambda_arn = var.orders_lambda_arn
      method     = "GET"
      path       = "/orders"
      auth       = true
    }

    orders = {
      lambda_arn = var.orders_lambda_arn
      method     = "POST"
      path       = "/orders"
      auth       = true
    }
  }
}


resource "aws_apigatewayv2_integration" "routes" {
  for_each               = local.api_functions
  api_id                 = aws_apigatewayv2_api.store.id
  integration_type       = "AWS_PROXY"
  integration_uri        = each.value.lambda_arn
  integration_method     = "POST"
  payload_format_version = "2.0"
}


resource "aws_apigatewayv2_route" "routes" {
  for_each  = local.api_functions
  api_id    = aws_apigatewayv2_api.store.id
  route_key = "${each.value.method} ${each.value.path}"
  target    = "integrations/${aws_apigatewayv2_integration.routes[each.key].id}"

  authorization_type = each.value.auth ? "JWT" : "NONE"
  authorizer_id      = each.value.auth ? aws_apigatewayv2_authorizer.cognito.id : null
}


resource "aws_lambda_permission" "api" {
  for_each      = local.api_functions
  statement_id  = "AllowApiGateway-${each.key}"
  action        = "lambda:InvokeFunction"
  function_name = each.value.lambda_arn
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.store.execution_arn}/*/*"
}

resource "aws_cloudwatch_log_group" "api" {
  name              = "/aws/apigateway/${var.name}-api"
  retention_in_days = var.log_retention_days
}

resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.store.id
  name        = "$default"
  auto_deploy = true
  access_log_settings {
    destination_arn = aws_cloudwatch_log_group.api.arn
    format = jsonencode({
      requestId      = "$context.requestId"
      ip             = "$context.identity.sourceIp"
      requestTime    = "$context.requestTime"
      httpMethod     = "$context.httpMethod"
      routeKey       = "$context.routeKey"
      status         = "$context.status"
      protocol       = "$context.protocol"
      responseLength = "$context.responseLength"
    })
  }
}
