resource "aws_cloudwatch_metric_alarm" "lambda_errors" {
  for_each            = toset([var.lambda_function_names[0], var.lambda_function_names[1], var.lambda_function_names[2], var.lambda_function_names[3]])
  alarm_name          = "${each.value}-errors"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "Errors"
  namespace           = "AWS/Lambda"
  period              = 300
  statistic           = "Sum"
  threshold           = 1
  treat_missing_data  = "notBreaching"
  dimensions          = { FunctionName = each.value }
}

resource "aws_cloudwatch_metric_alarm" "queue_age" {
  alarm_name          = "${var.name}-orders-oldest-message"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "ApproximateAgeOfOldestMessage"
  namespace           = "AWS/SQS"
  period              = 300
  statistic           = "Maximum"
  threshold           = 300
  treat_missing_data  = "notBreaching"
  dimensions          = { QueueName = var.orders_queue_name }
}

resource "aws_cloudwatch_dashboard" "main" {
  dashboard_name = "${var.name}-dashboard"
  dashboard_body = jsonencode({
    widgets = [
      { type = "metric", x = 0, y = 0, width = 12, height = 6, properties = {
        title = "Lambda errors", view = "timeSeries", region = var.aws_region, stat = "Sum", period = 300,
        metrics = [
          ["AWS/Lambda", "Errors", "FunctionName", var.lambda_function_names[0]],
          ["AWS/Lambda", "Errors", "FunctionName", var.lambda_function_names[1]],
          ["AWS/Lambda", "Errors", "FunctionName", var.lambda_function_names[2]],
          ["AWS/Lambda", "Errors", "FunctionName", var.lambda_function_names[3]]
        ]
      } },
      { type = "metric", x = 12, y = 0, width = 12, height = 6, properties = {
        title   = "Orders queue depth", view = "timeSeries", region = var.aws_region, stat = "Average", period = 300,
        metrics = [["AWS/SQS", "ApproximateNumberOfMessagesVisible", "QueueName", var.orders_queue_name]]
      } }
    ]
  })
}
