variable "aws_region" {
  description = "AWS region for provisioning resources"
  type        = string
  default     = "us-east-1"
}

variable "aws_profile" {
  description = "AWS CLI profile to use"
  type        = string
  default     = "default"
}

variable "environment" {
  description = "Deployment environment tag"
  type        = string
  default     = "lab"
}

variable "function_name" {
  description = "Name of the Lambda function"
  type        = string
  default     = "cloudops-incident-api"
}

variable "api_name" {
  description = "Name of the API Gateway HTTP API"
  type        = string
  default     = "cloudops-incident-gateway"
}

variable "dynamodb_table_name" {
  description = "Name of the DynamoDB table for incident tracking"
  type        = string
  default     = "cloudops-incidents"
}
