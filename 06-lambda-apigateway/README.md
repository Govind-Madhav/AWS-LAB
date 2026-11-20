# Experiment 6: AWS Lambda Integrated with API Gateway

This folder contains a Python Lambda function and a Terraform configuration to provision a serverless RESTful/HTTP API via AWS API Gateway pointing to an AWS Lambda function.

## Learning Objectives (CO3 & CO5)
- Deploy AWS Lambda functions and API Gateways using Infrastructure as Code (Terraform).
- Automate serverless networking, invocation permissions, and scaling.
- Configure IAM execution roles with CloudWatch logging permissions.

## Architecture Components
- **Lambda Function (`aws_lambda_function`):** Python 3.11 function executing business logic and returning structured JSON responses.
- **IAM Execution Role (`aws_iam_role` & `aws_iam_role_policy_attachment`):** Execution role attached with `AWSLambdaBasicExecutionRole` allowing Lambda to write logs to CloudWatch.
- **CloudWatch Log Group (`aws_cloudwatch_log_group`):** Manages retention for function execution logs (`/aws/lambda/lab-api-lambda`).
- **HTTP API Gateway v2 (`aws_apigatewayv2_api`):** Lightweight, high-performance API Gateway routing public internet traffic to the backend.
- **API Gateway Integration (`aws_apigatewayv2_integration`):** `AWS_PROXY` payload version 2.0 integration routing requests to the Lambda function.
- **API Gateway Route (`aws_apigatewayv2_route`):** `$default` route capturing all HTTP methods and paths.
- **API Gateway Stage (`aws_apigatewayv2_stage`):** `$default` stage with `auto_deploy = true`.
- **Lambda Permission (`aws_lambda_permission`):** Grants the API Gateway service permission to invoke the Lambda function.

## File Structure
- `lambda_function.py`: Python code for the Lambda handler.
- `main.tf`: Core Terraform resources for Lambda, IAM, API Gateway, and permissions.
- `providers.tf`: Provider requirements and AWS provider configuration.
- `variables.tf`: Configurable parameters (region, profile, names).
- `outputs.tf`: Outputs providing the API endpoint, invoke URL, and test commands.

## How to Deploy

1. Initialize Terraform plugins:
   ```bash
   terraform init
   ```

2. Review the execution plan:
   ```bash
   terraform plan
   ```

3. Provision the resources:
   ```bash
   terraform apply
   ```

4. Test the deployment:
   ```bash
   curl $(terraform output -raw api_invoke_url)
   ```

5. Clean up resources when done:
   ```bash
   terraform destroy
   ```
