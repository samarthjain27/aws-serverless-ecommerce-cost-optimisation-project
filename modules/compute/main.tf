data "aws_iam_policy_document" "lambda_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "products" {
  name               = "${var.name}-products-lambda-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json
}
resource "aws_iam_role" "cart" {
  name               = "${var.name}-cart-lambda-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json
}
resource "aws_iam_role" "orders" {
  name               = "${var.name}-orders-lambda-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json
}
resource "aws_iam_role" "processor" {
  name               = "${var.name}-processor-lambda-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json
}

resource "aws_iam_role_policy_attachment" "lambda_basic" {
  for_each   = toset([aws_iam_role.products.name, aws_iam_role.cart.name, aws_iam_role.orders.name, aws_iam_role.processor.name])
  role       = each.value
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_iam_role_policy" "products" {
  name   = "${var.name}-products-access"
  role   = aws_iam_role.products.id
  policy = jsonencode({ Version = "2012-10-17", Statement = [{ Effect = "Allow", Action = ["dynamodb:GetItem", "dynamodb:Query", "dynamodb:Scan"], Resource = var.products_table_arn }] })
}
resource "aws_iam_role_policy" "cart" {
  name   = "${var.name}-cart-access"
  role   = aws_iam_role.cart.id
  policy = jsonencode({ Version = "2012-10-17", Statement = [{ Effect = "Allow", Action = ["dynamodb:GetItem", "dynamodb:PutItem", "dynamodb:UpdateItem", "dynamodb:DeleteItem", "dynamodb:Query"], Resource = var.cart_table_arn }] })
}

resource "aws_iam_role_policy" "orders" {
  name = "${var.name}-orders-access"
  role = aws_iam_role.orders.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "dynamodb:PutItem",
          "dynamodb:GetItem",
          "dynamodb:Query"
        ]
        Resource = [
          var.orders_table_arn,
          "${var.orders_table_arn}/index/*"
        ]
      },
      {
        Effect   = "Allow"
        Action   = ["dynamodb:GetItem"]
        Resource = var.products_table_arn
      },
      {
        Effect   = "Allow"
        Action   = ["sqs:SendMessage"]
        Resource = var.orders_queue_arn
      }
    ]
  })
}
resource "aws_iam_role_policy" "processor" {
  name = "${var.name}-processor-access"
  role = aws_iam_role.processor.id
  policy = jsonencode({ Version = "2012-10-17", Statement = [
    { Effect = "Allow", Action = ["dynamodb:UpdateItem", "dynamodb:GetItem"], Resource = var.orders_table_arn },
    { Effect = "Allow", Action = ["events:PutEvents"], Resource = var.event_bus_arn },
    { Effect = "Allow", Action = ["sqs:ReceiveMessage", "sqs:DeleteMessage", "sqs:GetQueueAttributes", "sqs:ChangeMessageVisibility"], Resource = var.orders_queue_arn }
  ] })
}

# Package each function from its own source directory.
data "archive_file" "products" {
  type        = "zip"
  source_file = "${path.module}/lambda/products/handler.py"
  output_path = "${path.module}/.build/products.zip"
}
data "archive_file" "cart" {
  type        = "zip"
  source_file = "${path.module}/lambda/cart/handler.py"
  output_path = "${path.module}/.build/cart.zip"
}
data "archive_file" "orders" {
  type        = "zip"
  source_file = "${path.module}/lambda/orders/handler.py"
  output_path = "${path.module}/.build/orders.zip"
}
data "archive_file" "processor" {
  type        = "zip"
  source_file = "${path.module}/lambda/order_processor/handler.py"
  output_path = "${path.module}/.build/order_processor.zip"
}

resource "aws_cloudwatch_log_group" "lambda" {
  for_each          = toset(["products", "cart", "orders", "order-processor"])
  name              = "/aws/lambda/${var.name}-${each.value}"
  retention_in_days = var.log_retention_days
}

resource "aws_lambda_function" "products" {
  function_name    = "${var.name}-products"
  role             = aws_iam_role.products.arn
  handler          = "handler.lambda_handler"
  runtime          = "python3.12"
  filename         = data.archive_file.products.output_path
  source_code_hash = data.archive_file.products.output_base64sha256
  timeout          = 15
  memory_size      = 128
  environment { variables = { PRODUCTS_TABLE = var.products_table_name } }
  depends_on = [aws_cloudwatch_log_group.lambda, aws_iam_role_policy_attachment.lambda_basic, aws_iam_role_policy.products]
  tags       = var.tags
}

resource "aws_lambda_function" "cart" {
  function_name    = "${var.name}-cart"
  role             = aws_iam_role.cart.arn
  handler          = "handler.lambda_handler"
  runtime          = "python3.12"
  filename         = data.archive_file.cart.output_path
  source_code_hash = data.archive_file.cart.output_base64sha256
  timeout          = 15
  memory_size      = 128
  environment { variables = { CART_TABLE = var.cart_table_name } }
  depends_on = [aws_cloudwatch_log_group.lambda, aws_iam_role_policy_attachment.lambda_basic, aws_iam_role_policy.cart]
  tags       = var.tags
}

resource "aws_lambda_function" "orders" {
  function_name    = "${var.name}-orders"
  role             = aws_iam_role.orders.arn
  handler          = "handler.lambda_handler"
  runtime          = "python3.12"
  filename         = data.archive_file.orders.output_path
  source_code_hash = data.archive_file.orders.output_base64sha256
  timeout          = 15
  memory_size      = 128
  environment {
    variables = {
      ORDERS_TABLE     = var.orders_table_name
      ORDERS_QUEUE_URL = var.orders_queue_url
      PRODUCTS_TABLE   = var.products_table_name
    }
  }
  depends_on = [aws_cloudwatch_log_group.lambda, aws_iam_role_policy_attachment.lambda_basic, aws_iam_role_policy.orders]
  tags       = var.tags
}

resource "aws_lambda_function" "processor" {
  function_name    = "${var.name}-order-processor"
  role             = aws_iam_role.processor.arn
  handler          = "handler.lambda_handler"
  runtime          = "python3.12"
  filename         = data.archive_file.processor.output_path
  source_code_hash = data.archive_file.processor.output_base64sha256
  timeout          = 30
  memory_size      = 128
  environment { variables = { ORDERS_TABLE = var.orders_table_name, EVENT_BUS_NAME = var.event_bus_name } }
  depends_on = [aws_cloudwatch_log_group.lambda, aws_iam_role_policy_attachment.lambda_basic, aws_iam_role_policy.processor]
  tags       = var.tags
}

resource "aws_lambda_event_source_mapping" "orders_queue" {
  event_source_arn        = var.orders_queue_arn
  function_name           = aws_lambda_function.processor.arn
  batch_size              = 5
  function_response_types = ["ReportBatchItemFailures"]
}
