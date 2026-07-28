# ==============================================================================
# AWS Lab Terraform Configuration
# ==============================================================================

terraform {
  required_version = ">= 1.0.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }
}

# ------------------------------------------------------------------------------
# Provider Configuration
# ------------------------------------------------------------------------------
provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile # Points to the AWS CLI profile we want to use
}

# ------------------------------------------------------------------------------
# Input Variables
# ------------------------------------------------------------------------------
variable "aws_region" {
  description = "The AWS region to deploy resources into"
  type        = string
  default     = "us-east-1"
}

variable "aws_profile" {
  description = "The AWS CLI profile to use (e.g., Govind or Govind-Madhav)"
  type        = string
  default     = "default"
}

# ------------------------------------------------------------------------------
# Resources
# ------------------------------------------------------------------------------

# Generate a random ID for a globally unique S3 bucket name
resource "random_id" "bucket_suffix" {
  byte_length = 4
}

# Real AWS S3 Bucket
resource "aws_s3_bucket" "lab_bucket" {
  bucket = "aws-lab-bucket-${random_id.bucket_suffix.hex}"

  tags = {
    Name        = "AWS Lab S3 Bucket"
    Environment = "Lab"
    ManagedBy   = "Terraform"
  }
}

# ------------------------------------------------------------------------------
# Outputs
# ------------------------------------------------------------------------------
output "s3_bucket_name" {
  value       = aws_s3_bucket.lab_bucket.bucket
  description = "The name of the created S3 bucket on your AWS account"
}
