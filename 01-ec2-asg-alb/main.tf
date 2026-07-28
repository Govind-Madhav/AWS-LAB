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
  name_prefix = "lab-alb-sg-"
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

# 4. Security Group for EC2 (Allows ingress ONLY from ALB Security Group, plus SSH)
resource "aws_security_group" "instance_sg" {
  name_prefix = "lab-instance-sg-"
  description = "Allows HTTP traffic from ALB and SSH access"
  vpc_id      = data.aws_vpc.custom.id

  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb_sg.id]
  }

  ingress {
    from_port   = 22
    to_port     = 22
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

  user_data = base64encode(replace(<<-EOF
#!/bin/bash
# Write native Python HTTP Web Server script directly to the user's home directory
cat << 'PY_EOF' > /home/ec2-user/simple_server.py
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
            headers_str += f"<span>{name}:</span> {value}\n"
            
        html = f"""<!DOCTYPE html>
<html>
<head>
    <title>AWS Cloud Dashboard - Lab 1</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Outfit:wght@300;400;600;800&family=JetBrains+Mono&display=swap" rel="stylesheet">
    <style>
        :root {{
            --bg-color: #0b0f19;
            --card-bg: rgba(17, 25, 40, 0.75);
            --border-color: rgba(255, 255, 255, 0.1);
            --accent-primary: #3b82f6;
            --accent-secondary: #8b5cf6;
            --text-primary: #f3f4f6;
            --text-secondary: #9ca3af;
            --glow: 0 0 20px rgba(59, 130, 246, 0.3);
        }}

        body {{
            font-family: 'Outfit', sans-serif;
            background: radial-gradient(circle at 50% 50%, #1e1b4b 0%, var(--bg-color) 80%);
            color: var(--text-primary);
            margin: 0;
            padding: 40px 20px;
            min-height: 100vh;
            display: flex;
            justify-content: center;
            align-items: center;
            overflow-x: hidden;
        }}

        .dashboard {{
            background: var(--card-bg);
            backdrop-filter: blur(16px) saturate(180%);
            -webkit-backdrop-filter: blur(16px) saturate(180%);
            border: 1px solid var(--border-color);
            border-radius: 24px;
            padding: 40px;
            width: 100%;
            max-width: 680px;
            box-shadow: 0 8px 32px 0 rgba(0, 0, 0, 0.37);
            position: relative;
            animation: fadeIn 0.8s ease-out;
        }}

        .dashboard::before {{
            content: '';
            position: absolute;
            top: -2px;
            left: -2px;
            right: -2px;
            bottom: -2px;
            background: linear-gradient(135deg, var(--accent-primary), var(--accent-secondary));
            border-radius: 26px;
            z-index: -1;
            opacity: 0.15;
        }}

        h1 {{
            font-size: 2.2rem;
            font-weight: 800;
            margin-top: 0;
            margin-bottom: 8px;
            background: linear-gradient(to right, #60a5fa, #a78bfa);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
            letter-spacing: -0.5px;
        }}

        .subtitle {{
            color: var(--text-secondary);
            font-size: 1rem;
            margin-bottom: 30px;
        }}

        .status-badge {{
            background: rgba(16, 185, 129, 0.1);
            color: #34d399;
            border: 1px solid rgba(16, 185, 129, 0.2);
            padding: 6px 16px;
            border-radius: 99px;
            font-size: 0.8rem;
            font-weight: 600;
            display: inline-flex;
            align-items: center;
            margin-bottom: 25px;
        }}

        .metrics-grid {{
            display: grid;
            grid-template-columns: 1fr;
            gap: 16px;
            margin-bottom: 30px;
        }}

        @media (min-width: 480px) {{
            .metrics-grid {{
                grid-template-columns: 1fr 1fr;
            }}
            .metric-card.full-width {{
                grid-column: span 2;
            }}
        }}

        .metric-card {{
            background: rgba(255, 255, 255, 0.03);
            border: 1px solid rgba(255, 255, 255, 0.05);
            border-radius: 16px;
            padding: 20px;
            transition: all 0.3s cubic-bezier(0.4, 0, 0.2, 1);
        }}

        .metric-card:hover {{
            transform: translateY(-4px);
            background: rgba(255, 255, 255, 0.05);
            border-color: rgba(59, 130, 246, 0.3);
            box-shadow: var(--glow);
        }}

        .metric-label {{
            font-size: 0.8rem;
            text-transform: uppercase;
            letter-spacing: 0.5px;
            color: var(--text-secondary);
            margin-bottom: 6px;
        }}

        .metric-value {{
            font-size: 1.25rem;
            font-weight: 600;
            color: var(--text-primary);
        }}

        .metric-value.mono {{
            font-family: 'JetBrains Mono', monospace;
            font-size: 1.1rem;
        }}

        .pulse-dot {{
            width: 8px;
            height: 8px;
            background-color: #10b981;
            border-radius: 50%;
            display: inline-block;
            margin-right: 8px;
            box-shadow: 0 0 8px #10b981;
            animation: pulse 1.5s infinite;
        }}

        .headers-section {{
            margin-top: 30px;
        }}

        .headers-title {{
            font-size: 1rem;
            font-weight: 600;
            margin-bottom: 12px;
            color: var(--text-primary);
        }}

        .headers-code {{
            font-family: 'JetBrains Mono', monospace;
            font-size: 0.85rem;
            background: #060913;
            border: 1px solid rgba(255, 255, 255, 0.05);
            border-radius: 12px;
            padding: 20px;
            color: #38bdf8;
            overflow-x: auto;
            max-height: 220px;
            line-height: 1.6;
        }}

        .headers-code span {{
            color: var(--text-secondary);
        }}

        @keyframes fadeIn {{
            from {{ opacity: 0; transform: translateY(10px); }}
            to {{ opacity: 1; transform: translateY(0); }}
        }}

        @keyframes pulse {{
            0% {{ transform: scale(0.95); box-shadow: 0 0 0 0 rgba(16, 185, 129, 0.7); }}
            70% {{ transform: scale(1); box-shadow: 0 0 0 8px rgba(16, 185, 129, 0); }}
            100% {{ transform: scale(0.95); box-shadow: 0 0 0 0 rgba(16, 185, 129, 0); }}
        }}
    </style>
</head>
<body>
    <div class="dashboard">
        <div class="status-badge">
            <span class="pulse-dot"></span>Active Instance
        </div>
        
        <h1>AWS Auto Scaling Dashboard</h1>
        <div class="subtitle">EC2 Application Load Balancer Environment &bull; Lab 1</div>
        
        <div class="metrics-grid">
            <div class="metric-card">
                <div class="metric-label">Instance Hostname</div>
                <div class="metric-value">{hostname}</div>
            </div>
            
            <div class="metric-card">
                <div class="metric-label">Local IP Address</div>
                <div class="metric-value mono">{local_ip}</div>
            </div>
            
            <div class="metric-card full-width">
                <div class="metric-label">Your Client IP Address</div>
                <div class="metric-value mono">{client_ip}</div>
            </div>
        </div>
        
        <div class="headers-section">
            <div class="headers-title">Incoming HTTP Request Headers</div>
            <pre class="headers-code">{headers_str}</pre>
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

# Change ownership of the script to the default EC2 user
chown ec2-user:ec2-user /home/ec2-user/simple_server.py

# Create systemd service to run the Python server in the background automatically
cat << 'SYS_EOF' > /etc/systemd/system/python-webserver.service
[Unit]
Description=Simple Python Web Server
After=network.target

[Service]
Type=simple
ExecStart=/usr/bin/python3 /home/ec2-user/simple_server.py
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
  , "\r\n", "\n"))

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
