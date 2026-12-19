resource "aws_sqs_queue" "orders_dlq" {
  name                      = "${var.name}-orders-dlq"
  message_retention_seconds = 1209600
  sqs_managed_sse_enabled   = true
}

resource "aws_sqs_queue" "orders" {
  name                       = "${var.name}-orders-queue"
  visibility_timeout_seconds = 180
  message_retention_seconds  = 345600
  sqs_managed_sse_enabled    = true
  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.orders_dlq.arn
    maxReceiveCount     = 5
  })
}

resource "aws_cloudwatch_event_bus" "orders" {
  name = "${var.name}-order-events"
}

resource "aws_cloudwatch_log_group" "order_events" {
  name              = "/aws/events/${var.name}-order-events"
  retention_in_days = var.log_retention_days
}

resource "aws_cloudwatch_event_rule" "order_processed" {
  name           = "${var.name}-order-processed"
  event_bus_name = aws_cloudwatch_event_bus.orders.name
  event_pattern = jsonencode({
    source        = ["nova.orders"]
    "detail-type" = ["OrderProcessed"]
  })
}

resource "aws_cloudwatch_event_target" "order_events_log" {
  rule           = aws_cloudwatch_event_rule.order_processed.name
  event_bus_name = aws_cloudwatch_event_bus.orders.name
  target_id      = "order-events-cloudwatch"
  arn            = aws_cloudwatch_log_group.order_events.arn
  depends_on     = [aws_cloudwatch_log_resource_policy.eventbridge_to_logs]
}

resource "aws_cloudwatch_log_resource_policy" "eventbridge_to_logs" {
  policy_name = "${var.name}-eventbridge-to-logs"
  policy_document = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "EventBridgeToCloudWatchLogs"
      Effect    = "Allow"
      Principal = { Service = ["events.amazonaws.com", "delivery.logs.amazonaws.com"] }
      Action    = ["logs:CreateLogStream", "logs:PutLogEvents"]
      Resource  = "${aws_cloudwatch_log_group.order_events.arn}:*"
    }]
  })
}
