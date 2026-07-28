# Experiment 6: AWS Lambda Integrated with API Gateway

This folder contains a Python Lambda function and a Terraform configuration to provision a RESTful API via API Gateway pointing to the Lambda.

## Learning Objectives (CO3 & CO5)
- Deploy AWS Lambda functions and API Gateways.
- Automate serverless networking and scaling.

## Architecture Components
- **Lambda Function:** Python script executing business logic (returning simple HTTP response).
- **IAM Role:** Execution role allowing the Lambda function to log to CloudWatch.
- **API Gateway (HTTP or REST API):** Exposes routes to the public internet and forwards requests to the Lambda function.
- **Lambda Permission:** Grants API Gateway permissions to invoke the Lambda function.

## How to Deploy
Initialize and apply via Terraform:
```bash
terraform init
terraform apply
```
Once deployed, Terraform will output the HTTP API Endpoint.
