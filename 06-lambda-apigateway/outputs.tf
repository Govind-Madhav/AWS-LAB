output "dashboard_url" {
  description = "Public URL for the CloudOps Incident Operations Dashboard (Open in browser)"
  value       = aws_apigatewayv2_stage.default.invoke_url
}

output "api_endpoint" {
  description = "The HTTP API Gateway default endpoint URL"
  value       = aws_apigatewayv2_api.http_api.api_endpoint
}

output "dynamodb_table" {
  description = "DynamoDB table storing incident tickets"
  value       = aws_dynamodb_table.incidents.name
}

output "lambda_function" {
  description = "Lambda function name handling business logic & API routing"
  value       = aws_lambda_function.api_lambda.function_name
}

output "test_curl_command" {
  description = "CURL command to test fetching incidents from API Gateway"
  value       = "curl -s ${aws_apigatewayv2_stage.default.invoke_url}api/incidents"
}
