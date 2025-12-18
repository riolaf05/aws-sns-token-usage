output "api_endpoint" {
  description = "URL endpoint per accedere all'API"
  value       = "${aws_api_gateway_stage.api_stage.invoke_url}/totalTokenUsage"
}

output "api_key" {
  description = "API Key per autenticazione (header x-api-key)"
  value       = aws_api_gateway_api_key.api_key.value
  sensitive   = true
}

output "sns_topic_arn" {
  description = "ARN del topic SNS totalTokenUsage"
  value       = aws_sns_topic.total_token_usage.arn
}

output "dynamodb_table_name" {
  description = "Nome della tabella DynamoDB"
  value       = aws_dynamodb_table.total_token_usage.name
}

output "write_lambda_name" {
  description = "Nome della Lambda function per scrivere"
  value       = aws_lambda_function.write_token_usage.function_name
}

output "read_lambda_name" {
  description = "Nome della Lambda function per leggere"
  value       = aws_lambda_function.read_token_usage.function_name
}
