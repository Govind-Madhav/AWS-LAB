# -----------------------------------------------------------------------------
# Archive Lambda Code
# -----------------------------------------------------------------------------
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "${path.module}/lambda_function.py"
  output_path = "${path.module}/lambda_function.zip"
}

# -----------------------------------------------------------------------------
# Amazon DynamoDB Table (Free Tier Compliant: PAY_PER_REQUEST, $0 Idle Cost)
# -----------------------------------------------------------------------------
resource "aws_dynamodb_table" "incidents" {
  name         = var.dynamodb_table_name
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }

  tags = {
    Environment = var.environment
    Lab         = "06-lambda-apigateway"
    Project     = "CloudOps-Incident-Manager"
  }
}

# -----------------------------------------------------------------------------
# IAM Role and Policies (Principle of Least Privilege)
# -----------------------------------------------------------------------------
resource "aws_iam_role" "lambda_role" {
  name = "cloudops_incident_lambda_role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Environment = var.environment
    Lab         = "06-lambda-apigateway"
  }
}

# Basic Execution Policy (Allows CloudWatch logging)
resource "aws_iam_role_policy_attachment" "lambda_basic_execution" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# Scoped Policy: Restrict DynamoDB access strictly to this table
resource "aws_iam_policy" "lambda_dynamodb" {
  name        = "cloudops_incident_dynamodb_policy"
  description = "Scoped DynamoDB permissions for CloudOps Incident Tracker"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "dynamodb:PutItem",
          "dynamodb:GetItem",
          "dynamodb:Scan",
          "dynamodb:UpdateItem",
          "dynamodb:DeleteItem"
        ]
        Resource = aws_dynamodb_table.incidents.arn
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "lambda_dynamodb_attach" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = aws_iam_policy.lambda_dynamodb.arn
}

# -----------------------------------------------------------------------------
# CloudWatch Log Group (Auto-expire logs after 7 days to preserve free storage)
# -----------------------------------------------------------------------------
resource "aws_cloudwatch_log_group" "lambda_logs" {
  name              = "/aws/lambda/${var.function_name}"
  retention_in_days = 7

  tags = {
    Environment = var.environment
    Lab         = "06-lambda-apigateway"
  }
}

# -----------------------------------------------------------------------------
# AWS Lambda Function (Serverless Compute, 128MB Memory)
# -----------------------------------------------------------------------------
resource "aws_lambda_function" "api_lambda" {
  filename         = data.archive_file.lambda_zip.output_path
  function_name    = var.function_name
  role             = aws_iam_role.lambda_role.arn
  handler          = "lambda_function.lambda_handler"
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256
  runtime          = "python3.11"
  timeout          = 10
  memory_size      = 128

  environment {
    variables = {
      TABLE_NAME = aws_dynamodb_table.incidents.name
    }
  }

  depends_on = [
    aws_iam_role_policy_attachment.lambda_basic_execution,
    aws_iam_role_policy_attachment.lambda_dynamodb_attach,
    aws_cloudwatch_log_group.lambda_logs
  ]

  tags = {
    Environment = var.environment
    Lab         = "06-lambda-apigateway"
    Project     = "CloudOps-Incident-Manager"
  }
}

# -----------------------------------------------------------------------------
# Amazon API Gateway (HTTP API v2 - Cost Effective & Low Latency)
# -----------------------------------------------------------------------------
resource "aws_apigatewayv2_api" "http_api" {
  name          = var.api_name
  protocol_type = "HTTP"
  description   = "Serverless HTTP API Gateway for CloudOps Incident Manager"

  cors_configuration {
    allow_origins = ["*"]
    allow_methods = ["GET", "POST", "PUT", "DELETE", "OPTIONS"]
    allow_headers = ["*"]
    max_age       = 300
  }

  tags = {
    Environment = var.environment
    Lab         = "06-lambda-apigateway"
  }
}

# API Gateway Integration with Lambda Proxy
resource "aws_apigatewayv2_integration" "lambda_integration" {
  api_id                 = aws_apigatewayv2_api.http_api.id
  integration_type       = "AWS_PROXY"
  integration_uri        = aws_lambda_function.api_lambda.invoke_arn
  integration_method     = "POST"
  payload_format_version = "2.0"
  description            = "Proxy integration for Lambda"
}

# Default Route (Matches all routes and forwards to Lambda router)
resource "aws_apigatewayv2_route" "default_route" {
  api_id    = aws_apigatewayv2_api.http_api.id
  route_key = "$default"
  target    = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
}

# API Gateway Stage ($default stage with auto-deploy)
resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.http_api.id
  name        = "$default"
  auto_deploy = true

  tags = {
    Environment = var.environment
    Lab         = "06-lambda-apigateway"
  }
}

# -----------------------------------------------------------------------------
# Lambda Permission for API Gateway Invocation
# -----------------------------------------------------------------------------
resource "aws_lambda_permission" "api_gateway" {
  statement_id  = "AllowAPIGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.api_lambda.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.http_api.execution_arn}/*/*"
}
