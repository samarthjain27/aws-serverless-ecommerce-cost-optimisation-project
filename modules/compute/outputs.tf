output "lambda_function_names" { value = [aws_lambda_function.products.function_name, aws_lambda_function.cart.function_name, aws_lambda_function.orders.function_name, aws_lambda_function.processor.function_name] }
output "products_lambda_arn" { value = aws_lambda_function.products.arn }
output "cart_lambda_arn" { value = aws_lambda_function.cart.arn }
output "orders_lambda_arn" { value = aws_lambda_function.orders.arn }
