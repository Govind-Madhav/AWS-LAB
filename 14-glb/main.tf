terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# ------------------------------------------------------------------------------
# VPC and Networking for GLB
# ------------------------------------------------------------------------------
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "glb-vpc"
  }
}

# Private Subnets for GLB Appliance instances
resource "aws_subnet" "private_subnet_1" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = cidrsubnet(var.vpc_cidr, 8, 1)
  availability_zone = "${var.aws_region}a"

  tags = {
    Name = "glb-private-subnet-1"
  }
}

resource "aws_subnet" "private_subnet_2" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = cidrsubnet(var.vpc_cidr, 8, 2)
  availability_zone = "${var.aws_region}b"

  tags = {
    Name = "glb-private-subnet-2"
  }
}

# ------------------------------------------------------------------------------
# Gateway Load Balancer (GLB)
# ------------------------------------------------------------------------------
resource "aws_lb" "glb" {
  name               = "demo-glb"
  load_balancer_type = "gateway"
  subnets            = [aws_subnet.private_subnet_1.id, aws_subnet.private_subnet_2.id]

  enable_deletion_protection = false

  tags = {
    Name = "demo-glb"
  }
}

resource "aws_lb_target_group" "glb_tg" {
  name     = "demo-glb-tg"
  port     = 6081
  protocol = "GENEVE"
  vpc_id   = aws_vpc.main.id

  # GLB uses GENEVE protocol on port 6081 with a 5-tuple flow-based algorithm.
  health_check {
    protocol = "TCP"
    port     = "80"
    interval = 10
  }

  tags = {
    Name = "demo-glb-tg"
  }
}

resource "aws_lb_listener" "glb_listener" {
  load_balancer_arn = aws_lb.glb.arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.glb_tg.arn
  }
}

# ------------------------------------------------------------------------------
# Gateway Load Balancer Endpoint Service
# ------------------------------------------------------------------------------
resource "aws_vpc_endpoint_service" "glb_service" {
  acceptance_required        = false
  gateway_load_balancer_arns = [aws_lb.glb.arn]

  tags = {
    Name = "glb-endpoint-service"
  }
}
