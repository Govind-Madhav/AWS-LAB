variable "aws_region" {
  description = "AWS region for deployment"
  type        = string
  default     = "us-east-1"
}

variable "aws_profile" {
  description = "AWS CLI profile to use"
  type        = string
  default     = "default"
}

variable "app_name" {
  description = "Name prefix for resources"
  type        = string
  default     = "fargate-tictactoe"
}

variable "container_image" {
  description = "Docker image for Fargate task. Defaults to ECR image or public demo container if empty."
  type        = string
  default     = "public.ecr.aws/docker/library/python:3.11-slim"
}

variable "fargate_cpu" {
  description = "Fargate instance CPU units"
  type        = string
  default     = "256"
}

variable "fargate_memory" {
  description = "Fargate instance memory (in MiB)"
  type        = string
  default     = "512"
}
