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

provider "aws" {
  alias  = "west"
  region = "us-west-1"
}

# ------------------------------------------------------------------------------
# VPC and Networking for NLB
# ------------------------------------------------------------------------------
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "nlb-vpc"
  }
}

# Public Subnets for NLB
resource "aws_subnet" "public_subnet_1" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = cidrsubnet(var.vpc_cidr, 8, 1)
  availability_zone       = "${var.aws_region}a"
  map_public_ip_on_launch = true

  tags = {
    Name = "nlb-public-subnet-1"
  }
}

resource "aws_subnet" "public_subnet_2" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = cidrsubnet(var.vpc_cidr, 8, 2)
  availability_zone       = "${var.aws_region}b"
  map_public_ip_on_launch = true

  tags = {
    Name = "nlb-public-subnet-2"
  }
}

# Internet Gateway for public access
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "nlb-igw"
  }
}

# Route Table for Public Subnets
resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "nlb-public-route-table"
  }
}

resource "aws_route_table_association" "public_1" {
  subnet_id      = aws_subnet.public_subnet_1.id
  route_table_id = aws_route_table.public_rt.id
}

resource "aws_route_table_association" "public_2" {
  subnet_id      = aws_subnet.public_subnet_2.id
  route_table_id = aws_route_table.public_rt.id
}

# ------------------------------------------------------------------------------
# EC2 Instances for NLB Verification Testing
# ------------------------------------------------------------------------------
data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023*-kernel-6.1-x86_64"]
  }
}

resource "aws_security_group" "nlb_backend_sg" {
  name        = "nlb-backend-sg"
  description = "Allow HTTP traffic for NLB targets"
  vpc_id      = aws_vpc.main.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "nlb-backend-sg"
  }
}

resource "aws_instance" "nlb_server_1" {
  ami                    = data.aws_ami.amazon_linux_2023.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.public_subnet_1.id
  vpc_security_group_ids = [aws_security_group.nlb_backend_sg.id]

  user_data = <<-EOF
              #!/bin/bash
              dnf install -y httpd
              systemctl start httpd
              systemctl enable httpd
              echo "<h1>Hello from NLB Backend Server 1 (Subnet 1)</h1>" > /var/www/html/index.html
              EOF

  tags = {
    Name = "nlb-backend-server-1"
  }
}

resource "aws_instance" "nlb_server_2" {
  ami                    = data.aws_ami.amazon_linux_2023.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.public_subnet_2.id
  vpc_security_group_ids = [aws_security_group.nlb_backend_sg.id]

  user_data = <<-EOF
              #!/bin/bash
              dnf install -y httpd
              systemctl start httpd
              systemctl enable httpd
              echo "<h1>Hello from NLB Backend Server 2 (Subnet 2)</h1>" > /var/www/html/index.html
              EOF

  tags = {
    Name = "nlb-backend-server-2"
  }
}

# ------------------------------------------------------------------------------
# Network Load Balancer (NLB)
# ------------------------------------------------------------------------------
resource "aws_lb" "nlb" {
  name               = "NLB-LAB"
  internal           = false
  load_balancer_type = "network"
  subnets            = [aws_subnet.public_subnet_1.id, aws_subnet.public_subnet_2.id]

  enable_deletion_protection       = false
  enable_cross_zone_load_balancing = true

  tags = {
    Name = "demo-nlb"
  }
}

resource "aws_lb_target_group" "nlb_tg" {
  name     = "nlb-tg"
  port     = 80
  protocol = "TCP"
  vpc_id   = aws_vpc.main.id

  # NLB uses a 5-tuple flow-based routing algorithm by default.

  health_check {
    protocol = "TCP"
    port     = "80"
    interval = 30
  }

  tags = {
    Name = "demo-nlb-tg"
  }
}

resource "aws_lb_target_group_attachment" "nlb_tg_attach_1" {
  target_group_arn = aws_lb_target_group.nlb_tg.arn
  target_id        = aws_instance.nlb_server_1.id
  port             = 80
}

resource "aws_lb_target_group_attachment" "nlb_tg_attach_2" {
  target_group_arn = aws_lb_target_group.nlb_tg.arn
  target_id        = aws_instance.nlb_server_2.id
  port             = 80
}

resource "aws_lb_listener" "nlb_listener" {
  load_balancer_arn = aws_lb.nlb.arn
  port              = "80"
  protocol          = "TCP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.nlb_tg.arn
  }
}

# ------------------------------------------------------------------------------
# N. California Infrastructure (us-west-1)
# ------------------------------------------------------------------------------
data "aws_availability_zones" "west" {
  provider = aws.west
  state    = "available"
}

resource "aws_vpc" "main_west" {
  provider             = aws.west
  cidr_block           = "10.1.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "nlb-vpc-west"
  }
}

resource "aws_subnet" "public_subnet_1_west" {
  provider                = aws.west
  vpc_id                  = aws_vpc.main_west.id
  cidr_block              = "10.1.1.0/24"
  availability_zone       = data.aws_availability_zones.west.names[0]
  map_public_ip_on_launch = true

  tags = {
    Name = "nlb-public-subnet-1-west"
  }
}

resource "aws_subnet" "public_subnet_2_west" {
  provider                = aws.west
  vpc_id                  = aws_vpc.main_west.id
  cidr_block              = "10.1.2.0/24"
  availability_zone       = data.aws_availability_zones.west.names[1]
  map_public_ip_on_launch = true

  tags = {
    Name = "nlb-public-subnet-2-west"
  }
}

resource "aws_internet_gateway" "igw_west" {
  provider = aws.west
  vpc_id   = aws_vpc.main_west.id

  tags = {
    Name = "nlb-igw-west"
  }
}

resource "aws_route_table" "public_rt_west" {
  provider = aws.west
  vpc_id   = aws_vpc.main_west.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw_west.id
  }

  tags = {
    Name = "nlb-public-route-table-west"
  }
}

resource "aws_route_table_association" "public_1_west" {
  provider       = aws.west
  subnet_id      = aws_subnet.public_subnet_1_west.id
  route_table_id = aws_route_table.public_rt_west.id
}

resource "aws_route_table_association" "public_2_west" {
  provider       = aws.west
  subnet_id      = aws_subnet.public_subnet_2_west.id
  route_table_id = aws_route_table.public_rt_west.id
}

data "aws_ami" "amazon_linux_2023_west" {
  provider    = aws.west
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023*-kernel-6.1-x86_64"]
  }
}

resource "aws_security_group" "nlb_backend_sg_west" {
  provider    = aws.west
  name        = "nlb-backend-sg-west"
  description = "Allow HTTP traffic for NLB targets"
  vpc_id      = aws_vpc.main_west.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "nlb-backend-sg-west"
  }
}

resource "aws_instance" "nlb_server_1_west" {
  provider               = aws.west
  ami                    = data.aws_ami.amazon_linux_2023_west.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.public_subnet_1_west.id
  vpc_security_group_ids = [aws_security_group.nlb_backend_sg_west.id]

  user_data = <<-EOF
              #!/bin/bash
              dnf install -y httpd
              systemctl start httpd
              systemctl enable httpd
              echo "<h1>Hello from NLB Backend Server 1 (Subnet 1 West)</h1>" > /var/www/html/index.html
              EOF

  tags = {
    Name = "nlb-backend-server-1-west"
  }
}

resource "aws_instance" "nlb_server_2_west" {
  provider               = aws.west
  ami                    = data.aws_ami.amazon_linux_2023_west.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.public_subnet_2_west.id
  vpc_security_group_ids = [aws_security_group.nlb_backend_sg_west.id]

  user_data = <<-EOF
              #!/bin/bash
              dnf install -y httpd
              systemctl start httpd
              systemctl enable httpd
              echo "<h1>Hello from NLB Backend Server 2 (Subnet 2 West)</h1>" > /var/www/html/index.html
              EOF

  tags = {
    Name = "nlb-backend-server-2-west"
  }
}

resource "aws_lb" "nlb_west" {
  provider           = aws.west
  name               = "NLB-LAB-west"
  internal           = false
  load_balancer_type = "network"
  subnets            = [aws_subnet.public_subnet_1_west.id, aws_subnet.public_subnet_2_west.id]

  enable_deletion_protection       = false
  enable_cross_zone_load_balancing = true

  tags = {
    Name = "demo-nlb-west"
  }
}

resource "aws_lb_target_group" "nlb_tg_west" {
  provider = aws.west
  name     = "nlb-tg-west"
  port     = 80
  protocol = "TCP"
  vpc_id   = aws_vpc.main_west.id

  health_check {
    protocol = "TCP"
    port     = "80"
    interval = 30
  }

  tags = {
    Name = "demo-nlb-tg-west"
  }
}

resource "aws_lb_target_group_attachment" "nlb_tg_attach_1_west" {
  provider         = aws.west
  target_group_arn = aws_lb_target_group.nlb_tg_west.arn
  target_id        = aws_instance.nlb_server_1_west.id
  port             = 80
}

resource "aws_lb_target_group_attachment" "nlb_tg_attach_2_west" {
  provider         = aws.west
  target_group_arn = aws_lb_target_group.nlb_tg_west.arn
  target_id        = aws_instance.nlb_server_2_west.id
  port             = 80
}

resource "aws_lb_listener" "nlb_listener_west" {
  provider          = aws.west
  load_balancer_arn = aws_lb.nlb_west.arn
  port              = "80"
  protocol          = "TCP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.nlb_tg_west.arn
  }
}

# ------------------------------------------------------------------------------
# AWS Global Accelerator
# ------------------------------------------------------------------------------
resource "aws_globalaccelerator_accelerator" "main" {
  name            = "demo-accelerator"
  ip_address_type = "IPV4"
  enabled         = true
}

resource "aws_globalaccelerator_listener" "main" {
  accelerator_arn = aws_globalaccelerator_accelerator.main.id
  protocol        = "TCP"

  port_range {
    from_port = 80
    to_port   = 80
  }
}

resource "aws_globalaccelerator_endpoint_group" "east" {
  listener_arn          = aws_globalaccelerator_listener.main.id
  endpoint_group_region = var.aws_region

  endpoint_configuration {
    endpoint_id = aws_lb.nlb.arn
    weight      = 128
  }
}

resource "aws_globalaccelerator_endpoint_group" "west" {
  listener_arn          = aws_globalaccelerator_listener.main.id
  endpoint_group_region = "us-west-1"

  endpoint_configuration {
    endpoint_id = aws_lb.nlb_west.arn
    weight      = 128
  }
}
