terraform {
  required_version = ">= 1.0.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile
}

# Provision CloudFormation Stack using Terraform
resource "aws_cloudformation_stack" "ec2_stack" {
  name          = "ec2-provision-stack"
  template_body = file("${path.module}/template.yaml")

  parameters = {
    InstanceType = var.instance_type
  }

  tags = {
    Name        = "ec2-provision-stack"
    Environment = "Lab"
    ManagedBy   = "Terraform"
  }
}
