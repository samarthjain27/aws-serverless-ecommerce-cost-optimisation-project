output "orders_queue_arn" { value = aws_sqs_queue.orders.arn }
output "orders_queue_url" { value = aws_sqs_queue.orders.url }
output "event_bus_arn" { value = aws_cloudwatch_event_bus.orders.arn }
output "event_bus_name" { value = aws_cloudwatch_event_bus.orders.name }
