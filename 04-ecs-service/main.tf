provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile
}

# ECS Cluster
resource "aws_ecs_cluster" "ecs_service_cluster" {
  name = "lab-ecs-service-cluster"
}

# Target Group (Blue)
resource "aws_lb_target_group" "blue" {
  name        = "tg-blue"
  port        = 80
  protocol    = "HTTP"
  vpc_id      = "vpc-xxxxxxxx" # Replace with actual VPC ID
  target_type = "ip"
}

# Target Group (Green)
resource "aws_lb_target_group" "green" {
  name        = "tg-green"
  port        = 80
  protocol    = "HTTP"
  vpc_id      = "vpc-xxxxxxxx" # Replace with actual VPC ID
  target_type = "ip"
}

# ECS Service with Load Balancer config
# (Add aws_ecs_service pointing to Target Group)
