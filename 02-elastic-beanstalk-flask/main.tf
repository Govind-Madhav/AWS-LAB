# ==============================================================================
# AWS Lab 2: Elastic Beanstalk Flask Application
# ==============================================================================

terraform {
  required_version = ">= 1.0.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }
}

provider "aws" {
  region  = "us-east-1"
  profile = "default"
}

# ------------------------------------------------------------------------------
# 1. Fetch Custom VPC and Subnets (from Lab 00)
# ------------------------------------------------------------------------------
data "aws_vpc" "custom" {
  filter {
    name   = "tag:Name"
    values = ["lab-vpc"]
  }
}

data "aws_subnets" "public" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.custom.id]
  }
  filter {
    name   = "tag:Type"
    values = ["Public"]
  }
}

# ------------------------------------------------------------------------------
# 2. Package Flask Application into Zip File
# ------------------------------------------------------------------------------
data "archive_file" "app_zip" {
  type        = "zip"
  output_path = "${path.module}/app.zip"

  source {
    content  = file("${path.module}/application.py")
    filename = "application.py"
  }

  source {
    content  = file("${path.module}/requirements.txt")
    filename = "requirements.txt"
  }
}

# ------------------------------------------------------------------------------
# 3. Create S3 Bucket and Upload Application Zip
# ------------------------------------------------------------------------------
resource "random_id" "bucket_suffix" {
  byte_length = 4
}

resource "aws_s3_bucket" "eb_bucket" {
  bucket        = "eb-flask-app-bucket-${random_id.bucket_suffix.hex}"
  force_destroy = true

  tags = {
    Name        = "EB Application Zip Bucket"
    Environment = "Lab"
  }
}

resource "aws_s3_object" "eb_app_zip" {
  bucket = aws_s3_bucket.eb_bucket.id
  key    = "app-${data.archive_file.app_zip.output_md5}.zip"
  source = data.archive_file.app_zip.output_path
  etag   = data.archive_file.app_zip.output_md5

  tags = {
    Environment = "Lab"
  }
}

# ------------------------------------------------------------------------------
# 4. IAM Role and Instance Profile for Beanstalk Instances
# ------------------------------------------------------------------------------
resource "aws_iam_role" "eb_ec2_role" {
  name = "aws-elasticbeanstalk-ec2-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Environment = "Lab"
  }
}

# Attach standard Beanstalk policies to the role
resource "aws_iam_role_policy_attachment" "web_tier" {
  role       = aws_iam_role.eb_ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/AWSElasticBeanstalkWebTier"
}

# Wait, let's keep the standard policies:
# - AWSElasticBeanstalkWebTier
# - AWSElasticBeanstalkWorkerTier
# - AWSElasticBeanstalkMulticontainerDocker
resource "aws_iam_role_policy_attachment" "multicontainer" {
  role       = aws_iam_role.eb_ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/AWSElasticBeanstalkMulticontainerDocker"
}

resource "aws_iam_role_policy_attachment" "worker_tier" {
  role       = aws_iam_role.eb_ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/AWSElasticBeanstalkWorkerTier"
}

resource "aws_iam_instance_profile" "eb_ec2_profile" {
  name = "aws-elasticbeanstalk-ec2-profile"
  role = aws_iam_role.eb_ec2_role.name
}

# ------------------------------------------------------------------------------
# 5. Query Latest Elastic Beanstalk Python Solution Stack
# ------------------------------------------------------------------------------
data "aws_elastic_beanstalk_solution_stack" "python" {
  most_recent = true
  name_regex  = "^64bit Amazon Linux 2023 v.* running Python 3.11$"
}

# ------------------------------------------------------------------------------
# 6. Elastic Beanstalk Application & Version
# ------------------------------------------------------------------------------
resource "aws_elastic_beanstalk_application" "flask_app" {
  name        = "flask-beanstalk-app"
  description = "Flask Application deployed via Terraform on AWS Elastic Beanstalk"

  tags = {
    Environment = "Lab"
  }
}

resource "aws_elastic_beanstalk_application_version" "v1" {
  name        = "v1-${data.archive_file.app_zip.output_md5}"
  application = aws_elastic_beanstalk_application.flask_app.name
  description = "Initial Flask application version"
  bucket      = aws_s3_bucket.eb_bucket.id
  key         = aws_s3_object.eb_app_zip.id
}

# ------------------------------------------------------------------------------
# 7. Elastic Beanstalk Environment
# ------------------------------------------------------------------------------
resource "aws_elastic_beanstalk_environment" "flask_env" {
  name                = "flask-beanstalk-env"
  application         = aws_elastic_beanstalk_application.flask_app.name
  solution_stack_name = data.aws_elastic_beanstalk_solution_stack.python.name
  version_label       = aws_elastic_beanstalk_application_version.v1.name

  # Instance Type and Scaling Options
  setting {
    namespace = "aws:elasticbeanstalk:environment"
    name      = "EnvironmentType"
    value     = "SingleInstance" # Cost-effective single EC2 instance, no ALB
  }

  setting {
    namespace = "aws:autoscaling:launchconfiguration"
    name      = "InstanceType"
    value     = "t3.micro"
  }

  setting {
    namespace = "aws:autoscaling:launchconfiguration"
    name      = "IamInstanceProfile"
    value     = aws_iam_instance_profile.eb_ec2_profile.name
  }

  # Custom VPC Configuration
  setting {
    namespace = "aws:ec2:vpc"
    name      = "VpcId"
    value     = data.aws_vpc.custom.id
  }

  setting {
    namespace = "aws:ec2:vpc"
    name      = "Subnets"
    value     = join(",", data.aws_subnets.public.ids)
  }

  setting {
    namespace = "aws:ec2:vpc"
    name      = "AssociatePublicIpAddress"
    value     = "true" # Ensure instances in public subnets get public IP
  }

  # Environment Properties
  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "FLASK_ENV"
    value     = "production"
  }

  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "PARAM1"
    value     = "AWS-Elastic-Beanstalk-Flask-Lab"
  }

  tags = {
    Environment = "Lab"
  }
}

# ------------------------------------------------------------------------------
# 8. Outputs
# ------------------------------------------------------------------------------
output "eb_application_name" {
  value       = aws_elastic_beanstalk_application.flask_app.name
  description = "The name of the Elastic Beanstalk Application"
}

output "eb_environment_name" {
  value       = aws_elastic_beanstalk_environment.flask_env.name
  description = "The name of the Elastic Beanstalk Environment"
}

output "eb_environment_url" {
  value       = "http://${aws_elastic_beanstalk_environment.flask_env.endpoint_url}"
  description = "The public URL of the Flask Application"
}
