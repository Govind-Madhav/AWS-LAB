# Terraform setup for Elastic Beanstalk

provider "aws" {
  region  = "us-east-1"
  profile = "default"
}

# 1. Beanstalk Application
resource "aws_elastic_beanstalk_application" "tftest" {
  name        = "tf-test-desc"
  description = "tf-test-desc-application"
}

# 2. Beanstalk Environment
resource "aws_elastic_beanstalk_environment" "tfenvtest" {
  name                = "tf-test-env"
  application         = aws_elastic_beanstalk_application.tftest.name
  solution_stack_name = "64bit Amazon Linux 2023 v4.1.1 running Python 3.11"

  setting {
    namespace = "aws:autoscaling:launchconfiguration"
    name      = "IamInstanceProfile"
    value     = "aws-elasticbeanstalk-ec2-role" # Make sure this role exists in AWS
  }
}
