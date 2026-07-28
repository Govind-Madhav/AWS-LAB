# ==============================================================================
# AWS Lab 1: EC2 Auto Scaling with Application Load Balancer
# ==============================================================================

# 1. Fetch Custom VPC and Subnets by Tags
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

data "aws_subnets" "private" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.custom.id]
  }
  filter {
    name   = "tag:Type"
    values = ["Private"]
  }
}

# 2. Dynamic Query for Latest Amazon Linux 2023 AMI
data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023*-kernel-6.1-x86_64"]
  }
}

# 3. Security Group for ALB (Allows Inbound HTTP from everywhere)
resource "aws_security_group" "alb_sg" {
  name        = "lab-alb-sg"
  description = "Allows public inbound HTTP traffic"
  vpc_id      = data.aws_vpc.custom.id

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
    Name        = "lab-alb-sg"
    Environment = "Lab"
  }
}

# 4. Security Group for EC2 (Allows ingress ONLY from ALB Security Group)
resource "aws_security_group" "instance_sg" {
  name        = "lab-instance-sg"
  description = "Allows HTTP traffic only from the ALB security group"
  vpc_id      = data.aws_vpc.custom.id

  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb_sg.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "lab-instance-sg"
    Environment = "Lab"
  }
}

# 5. Application Load Balancer (ALB) Setup
resource "aws_lb" "alb" {
  name               = "lab-application-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb_sg.id]
  subnets            = data.aws_subnets.public.ids

  tags = {
    Name        = "lab-application-alb"
    Environment = "Lab"
  }
}

# 6. ALB Target Group
resource "aws_lb_target_group" "alb_tg" {
  name        = "lab-alb-target-group"
  port        = 80
  protocol    = "HTTP"
  vpc_id      = data.aws_vpc.custom.id
  target_type = "instance"

  health_check {
    path                = "/"
    port                = "80"
    protocol            = "HTTP"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 3
    unhealthy_threshold = 3
  }

  tags = {
    Name        = "lab-target-group"
    Environment = "Lab"
  }
}

# 7. ALB Listener
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.alb.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.alb_tg.arn
  }
}

# 8. EC2 Placement Group Setup
resource "aws_placement_group" "asg_pg" {
  name     = "lab-asg-placement-group"
  strategy = "spread"
}

# 9. EC2 Launch Template (with Python Web Server & IMDSv2 Security)
resource "aws_launch_template" "asg_template" {
  name_prefix   = "lab-asg-template-"
  image_id      = data.aws_ami.amazon_linux_2023.id
  instance_type = var.instance_type

  network_interfaces {
    associate_public_ip_address = true
    security_groups             = [aws_security_group.instance_sg.id]
  }

  user_data = base64encode(<<-EOF
              #!/bin/bash
              # Update packages
              dnf update -y

              # Write native Python HTTP Web Server script
              cat << 'PY_EOF' > /usr/local/bin/simple_server.py
              import http.server
              import socketserver
              import socket

              PORT = 80

              class SimpleHTTPRequestHandler(http.server.BaseHTTPRequestHandler):
                  def do_GET(self):
                      self.send_response(200)
                      self.send_header("Content-type", "text/html")
                      self.end_headers()
                      
                      # Get host and client details
                      hostname = socket.gethostname()
                      try:
                          # Try to get the local IP address
                          s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
                          s.connect(("8.8.8.8", 80))
                          local_ip = s.getsockname()[0]
                          s.close()
                      except Exception:
                          local_ip = "Unknown"
                          
                      client_ip = self.client_address[0]
                      
                      # Format headers
                      headers_str = ""
                      for name, value in self.headers.items():
                          headers_str += f"<b>{name}:</b> {value}<br>"
                          
                      html = f"""<!DOCTYPE html>
              <html>
              <head>
                  <title>AWS Lab 1 - ASG Instance</title>
                  <style>
                      body {{
                          font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
                          background-color: #f0f2f5;
                          color: #333;
                          margin: 0;
                          padding: 40px;
                      }}
                      .card {{
                          background: white;
                          border-radius: 8px;
                          box-shadow: 0 4px 6px rgba(0,0,0,0.1);
                          padding: 30px;
                          max-width: 600px;
                          margin: 0 auto;
                      }}
                      h1 {{
                          color: #1a73e8;
                          margin-top: 0;
                      }}
                      .metric {{
                          margin: 15px 0;
                          padding: 10px;
                          background-color: #f8f9fa;
                          border-left: 4px solid #1a73e8;
                          border-radius: 4px;
                      }}
                      .headers-container {{
                          background-color: #272822;
                          color: #f8f8f2;
                          padding: 15px;
                          border-radius: 4px;
                          font-family: monospace;
                          overflow-x: auto;
                          max-height: 200px;
                      }}
                  </style>
              </head>
              <body>
                  <div class="card">
                      <h1>Hello from EC2 Auto Scaling Group!</h1>
                      <p>This server is running directly on the host using Python.</p>
                      
                      <div class="metric">
                          <strong>Instance Hostname:</strong> {hostname}
                      </div>
                      <div class="metric">
                          <strong>Instance Local IP:</strong> {local_ip}
                      </div>
                      <div class="metric">
                          <strong>Your Client IP:</strong> {client_ip}
                      </div>
                      
                      <h3>HTTP Request Headers:</h3>
                      <div class="headers-container">
                          {headers_str}
                      </div>
                  </div>
              </body>
              </html>
              """
                      self.wfile.write(html.encode("utf-8"))

              handler = SimpleHTTPRequestHandler
              socketserver.TCPServer.allow_reuse_address = True
              with socketserver.TCPServer(("", PORT), handler) as httpd:
                  print(f"Serving HTTP on port {PORT}...")
                  httpd.serve_forever()
              PY_EOF

              # Create systemd service to run the Python server in the background
              cat << 'SYS_EOF' > /etc/systemd/system/python-webserver.service
              [Unit]
              Description=Simple Python Web Server
              After=network.target

              [Service]
              Type=simple
              ExecStart=/usr/bin/python3 /usr/local/bin/simple_server.py
              Restart=always
              User=root

              [Install]
              WantedBy=multi-user.target
              SYS_EOF

              # Reload systemd configuration, start and enable the python server service
              systemctl daemon-reload
              systemctl start python-webserver.service
              systemctl enable python-webserver.service
              EOF
  )

  # Enforce IMDSv2 for Security Best Practice
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name        = "lab-asg-instance"
      Environment = "Lab"
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

# 10. Auto Scaling Group (ASG) Setup
resource "aws_autoscaling_group" "asg" {
  name_prefix         = "lab-asg-"
  desired_capacity    = 2
  max_size            = 3
  min_size            = 1
  vpc_zone_identifier = data.aws_subnets.public.ids
  target_group_arns   = [aws_lb_target_group.alb_tg.arn]

  launch_template {
    id      = aws_launch_template.asg_template.id
    version = "$Latest"
  }

  health_check_type         = "ELB"
  health_check_grace_period = 300

  # Placement Strategy
  placement_group = aws_placement_group.asg_pg.id

  # Default Warmup Period
  default_instance_warmup = 300

  # ASG Group Metrics Collection (for CloudWatch)
  enabled_metrics = [
    "GroupMinSize",
    "GroupMaxSize",
    "GroupDesiredCapacity",
    "GroupInServiceInstances",
    "GroupPendingInstances",
    "GroupStandbyInstances",
    "GroupTerminatingInstances",
    "GroupTotalInstances"
  ]

  # Automatically trigger rolling update of instances on launch template changes
  instance_refresh {
    strategy = "Rolling"
    preferences {
      min_healthy_percentage = 50
    }
    triggers = ["tag"]
  }

  tag {
    key                 = "Environment"
    value               = "Lab"
    propagate_at_launch = true
  }

  lifecycle {
    create_before_destroy = true
  }
}

# 11. Dynamic Scaling Policy (Target Tracking by CPU)
resource "aws_autoscaling_policy" "cpu_scaling" {
  name                   = "lab-cpu-scaling"
  autoscaling_group_name = aws_autoscaling_group.asg.name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value = 50.0
  }
}
