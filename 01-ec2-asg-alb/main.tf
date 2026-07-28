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
        self.send_header("Content-type", "text/html; charset=utf-8")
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
        
        # Determine if this instance is A (Cat) or B (Dog) based on IP subnet
        is_a = ".3." in local_ip
        
        team_name = "TEAM CAT 🐈" if is_a else "TEAM DOG 🐕"
        team_color = "#ff79c6" if is_a else "#8be9fd"
        team_bg = "radial-gradient(circle at top, #2d122b 0%, #0d060c 80%)" if is_a else "radial-gradient(circle at top, #122a3a 0%, #060e14 80%)"
        card_glow = "0 0 25px rgba(255, 121, 198, 0.25)" if is_a else "0 0 25px rgba(139, 233, 253, 0.25)"
        
        description = "Instance A successfully pounced on your request from Private Subnet 1!" if is_a else "Instance B retrieved your request from Private Subnet 2!"
        graphic_html = """
        <div style="font-size: 80px; margin: 20px 0; animation: bounce 2s infinite;">
            🐱
        </div>
        """ if is_a else """
        <div style="font-size: 80px; margin: 20px 0; animation: bounce 2s infinite;">
            🐶
        </div>
        """

        # Format headers
        headers_str = ""
        for name, value in self.headers.items():
            headers_str += f"<span>{name}:</span> {value}\n"
            
        html = f"""<!DOCTYPE html>
<html>
<head>
    <title>AWS Cloud Battle - Cat vs Dog</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Outfit:wght@400;600;800&family=JetBrains+Mono&display=swap" rel="stylesheet">
    <style>
        body {{
            font-family: 'Outfit', sans-serif;
            background: {team_bg};
            color: #f3f4f6;
            margin: 0;
            padding: 20px;
            min-height: 100vh;
            display: flex;
            justify-content: center;
            align-items: center;
            box-sizing: border-box;
        }}

        .arena-card {{
            background: rgba(255, 255, 255, 0.02);
            backdrop-filter: blur(12px);
            -webkit-backdrop-filter: blur(12px);
            border: 1px solid rgba(255, 255, 255, 0.08);
            border-radius: 24px;
            padding: 40px;
            width: 100%;
            max-width: 520px;
            box-shadow: {card_glow};
            text-align: center;
            position: relative;
            animation: slideIn 0.5s ease-out;
        }}

        .team-title {{
            font-size: 2.2rem;
            font-weight: 800;
            color: {team_color};
            margin: 10px 0;
            text-shadow: 0 0 10px rgba(0, 0, 0, 0.5);
        }}

        .desc {{
            color: #9ca3af;
            font-size: 1rem;
            margin-bottom: 30px;
            line-height: 1.5;
        }}

        .btn-refresh {{
            background: linear-gradient(135deg, {team_color}, #bd93f9);
            color: #111827;
            font-weight: 800;
            font-size: 1rem;
            padding: 14px 28px;
            border: none;
            border-radius: 99px;
            cursor: pointer;
            box-shadow: 0 4px 15px rgba(0,0,0,0.2);
            transition: all 0.2s;
            text-decoration: none;
            display: inline-block;
            margin-bottom: 30px;
        }}

        .btn-refresh:hover {{
            transform: translateY(-2px);
            box-shadow: 0 6px 20px rgba(0,0,0,0.3);
        }}

        .btn-refresh:active {{
            transform: translateY(0);
        }}

        .tech-box {{
            background: rgba(0, 0, 0, 0.3);
            border: 1px solid rgba(255, 255, 255, 0.04);
            border-radius: 16px;
            padding: 20px;
            text-align: left;
        }}

        .tech-title {{
            font-size: 0.8rem;
            text-transform: uppercase;
            letter-spacing: 1px;
            color: #6b7280;
            margin-bottom: 12px;
            font-weight: 600;
        }}

        .tech-line {{
            display: flex;
            justify-content: space-between;
            margin-bottom: 8px;
            font-size: 0.9rem;
        }}

        .tech-line:last-child {{
            margin-bottom: 0;
        }}

        .label {{
            color: #9ca3af;
        }}

        .value {{
            font-family: 'JetBrains Mono', monospace;
            color: {team_color};
            font-weight: 600;
        }}

        @keyframes bounce {{
            0%, 100% {{ transform: translateY(0); }}
            50% {{ transform: translateY(-10px); }}
        }}

        @keyframes slideIn {{
            from {{ opacity: 0; transform: translateY(20px); }}
            to {{ opacity: 1; transform: translateY(0); }}
        }}
    </style>
</head>
<body>
    <div class="arena-card">
        <div style="font-size: 0.85rem; font-weight: 600; text-transform: uppercase; letter-spacing: 1.5px; color: #9ca3af;">
            ⚔️ ALB Battle Arena ⚔️
        </div>
        
        {graphic_html}
        
        <div class="team-title">{team_name}</div>
        <div class="desc">{description}</div>
        
        <button class="btn-refresh" onclick="window.location.reload();">
            🔄 Refresh to Load Balance
        </button>
        
        <div class="tech-box">
            <div class="tech-title">Load Balancer Telemetry</div>
            <div class="tech-line">
                <span class="label">Responding Host:</span>
                <span class="value">{hostname}</span>
            </div>
            <div class="tech-line">
                <span class="label">VPC Local IP:</span>
                <span class="value">{local_ip}</span>
            </div>
            <div class="tech-line">
                <span class="label">Your Public IP:</span>
                <span class="value">{client_ip}</span>
            </div>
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
  min_size            = 2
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
