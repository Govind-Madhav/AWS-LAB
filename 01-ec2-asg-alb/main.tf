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
        
        # Determine if this instance is A or B based on IP subnet
        is_a = ".3." in local_ip
        class_node_a = "node-active-target" if is_a else ""
        class_node_b = "node-active-target" if not is_a else ""
        class_label_a = "node-label-active" if is_a else ""
        class_label_b = "node-label-active" if not is_a else ""
        class_line_a = "flow-line-active-target" if is_a else ""
        class_line_b = "flow-line-active-target" if not is_a else ""
        instance_name = "Instance A (Private Subnet 1)" if is_a else "Instance B (Private Subnet 2)"

        # Format headers
        headers_str = ""
        for name, value in self.headers.items():
            headers_str += f"<span>{name}:</span> {value}\n"
            
        html = f"""<!DOCTYPE html>
<html>
<head>
    <title>AWS Architecture Visualizer</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Outfit:wght@300;400;600;800&family=JetBrains+Mono&display=swap" rel="stylesheet">
    <style>
        :root {{
            --bg-color: #080c14;
            --card-bg: rgba(13, 20, 35, 0.75);
            --border-color: rgba(255, 255, 255, 0.08);
            --accent-blue: #3b82f6;
            --accent-purple: #8b5cf6;
            --accent-green: #10b981;
            --text-primary: #f3f4f6;
            --text-secondary: #9ca3af;
        }}

        body {{
            font-family: 'Outfit', sans-serif;
            background: radial-gradient(circle at top, #111827 0%, var(--bg-color) 100%);
            color: var(--text-primary);
            margin: 0;
            padding: 30px 15px;
            min-height: 100vh;
            display: flex;
            justify-content: center;
            align-items: center;
            box-sizing: border-box;
        }}

        .container {{
            background: var(--card-bg);
            backdrop-filter: blur(16px);
            -webkit-backdrop-filter: blur(16px);
            border: 1px solid var(--border-color);
            border-radius: 24px;
            padding: 35px;
            width: 100%;
            max-width: 800px;
            box-shadow: 0 20px 50px rgba(0, 0, 0, 0.5);
            animation: fadeIn 0.6s cubic-bezier(0.16, 1, 0.3, 1);
        }}

        h1 {{
            font-size: 2rem;
            font-weight: 800;
            margin: 0 0 5px 0;
            background: linear-gradient(to right, #60a5fa, #a78bfa);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
            text-align: center;
            letter-spacing: -0.5px;
        }}

        .subtitle {{
            color: var(--text-secondary);
            font-size: 0.95rem;
            text-align: center;
            margin-bottom: 30px;
        }}

        .diagram-container {{
            background: rgba(255, 255, 255, 0.015);
            border: 1px solid rgba(255, 255, 255, 0.04);
            border-radius: 20px;
            padding: 25px;
            margin-bottom: 25px;
            display: flex;
            justify-content: center;
            align-items: center;
        }}

        svg {{
            width: 100%;
            max-width: 650px;
            height: auto;
        }}

        .node {{
            fill: #111827;
            stroke: rgba(255, 255, 255, 0.12);
            stroke-width: 1.5px;
            transition: all 0.3s ease;
        }}

        .node-active {{
            fill: rgba(59, 130, 246, 0.08);
            stroke: var(--accent-blue);
            stroke-width: 2px;
            filter: drop-shadow(0 0 8px rgba(59, 130, 246, 0.35));
        }}

        .node-active-target {{
            fill: rgba(16, 185, 129, 0.08);
            stroke: var(--accent-green);
            stroke-width: 2px;
            filter: drop-shadow(0 0 10px rgba(16, 185, 129, 0.45));
        }}

        .node-label {{
            font-family: 'Outfit', sans-serif;
            font-size: 11px;
            fill: var(--text-secondary);
            font-weight: 500;
            text-anchor: middle;
        }}

        .node-label-active {{
            fill: var(--text-primary);
            font-weight: 700;
        }}

        .icon-text {{
            font-size: 16px;
            text-anchor: middle;
            dominant-baseline: middle;
        }}

        .flow-line {{
            fill: none;
            stroke: rgba(255, 255, 255, 0.08);
            stroke-width: 2px;
            stroke-dasharray: 4, 4;
        }}

        .flow-line-active {{
            stroke: var(--accent-blue);
            stroke-dasharray: 6, 4;
            animation: dash 35s linear infinite;
        }}

        .flow-line-active-target {{
            stroke: var(--accent-green);
            stroke-dasharray: 6, 4;
            animation: dash 35s linear infinite;
        }}

        @keyframes dash {{
            to {{
                stroke-dashoffset: -1000;
            }}
        }}

        .info-grid {{
            display: grid;
            grid-template-columns: 1fr;
            gap: 16px;
            margin-bottom: 25px;
        }}

        @media (min-width: 480px) {{
            .info-grid {{
                grid-template-columns: 1fr 1fr;
            }}
            .info-card.full-width {{
                grid-column: span 2;
            }}
        }}

        .info-card {{
            background: rgba(255, 255, 255, 0.02);
            border: 1px solid rgba(255, 255, 255, 0.04);
            border-radius: 16px;
            padding: 20px;
            transition: all 0.3s ease;
        }}

        .info-card:hover {{
            transform: translateY(-2px);
            background: rgba(255, 255, 255, 0.04);
            border-color: rgba(59, 130, 246, 0.2);
        }}

        .info-label {{
            font-size: 0.75rem;
            color: var(--text-secondary);
            text-transform: uppercase;
            letter-spacing: 0.5px;
            margin-bottom: 6px;
        }}

        .info-value {{
            font-size: 1.15rem;
            font-weight: 600;
        }}

        .info-value.mono {{
            font-family: 'JetBrains Mono', monospace;
            font-size: 1rem;
            color: #60a5fa;
        }}

        .active-badge {{
            background: rgba(16, 185, 129, 0.1);
            color: #34d399;
            border: 1px solid rgba(16, 185, 129, 0.2);
            padding: 4px 12px;
            border-radius: 99px;
            font-size: 0.75rem;
            font-weight: 600;
            display: inline-flex;
            align-items: center;
            gap: 8px;
            margin-top: 5px;
        }}

        .pulse-dot {{
            width: 6px;
            height: 6px;
            background-color: #10b981;
            border-radius: 50%;
            animation: pulse 1.5s infinite;
        }}

        .headers-section {{
            margin-top: 25px;
        }}

        .headers-title {{
            font-size: 0.9rem;
            font-weight: 600;
            margin-bottom: 10px;
            color: var(--text-primary);
        }}

        pre {{
            font-family: 'JetBrains Mono', monospace;
            font-size: 0.8rem;
            background: #04060b;
            border: 1px solid rgba(255, 255, 255, 0.04);
            border-radius: 12px;
            padding: 18px;
            color: #38bdf8;
            overflow-x: auto;
            max-height: 180px;
            margin: 0;
            line-height: 1.6;
        }}

        pre span {{
            color: var(--text-secondary);
        }}

        @keyframes fadeIn {{
            from {{ opacity: 0; transform: translateY(15px); }}
            to {{ opacity: 1; transform: translateY(0); }}
        }}

        @keyframes pulse {{
            0% {{ transform: scale(0.95); box-shadow: 0 0 0 0 rgba(16, 185, 129, 0.7); }}
            70% {{ transform: scale(1); box-shadow: 0 0 0 6px rgba(16, 185, 129, 0); }}
            100% {{ transform: scale(0.95); box-shadow: 0 0 0 0 rgba(16, 185, 129, 0); }}
        }}
    </style>
</head>
<body>
    <div class="container">
        <h1>AWS Architecture Visualizer</h1>
        <div class="subtitle">Dynamic HTTP Request Flow tracing in your VPC</div>
        
        <div class="diagram-container">
            <svg viewBox="0 0 600 200">
                <!-- Connectors -->
                <path d="M 75 100 L 155 100" class="flow-line flow-line-active" />
                <path d="M 205 100 L 285 100" class="flow-line flow-line-active" />
                
                <!-- Path from ALB to Target A -->
                <path d="M 335 100 Q 400 50, 458 50" class="flow-line {class_line_a}" />
                
                <!-- Path from ALB to Target B -->
                <path d="M 335 100 Q 400 150, 458 150" class="flow-line {class_line_b}" />
                
                <!-- Client Node -->
                <circle cx="50" cy="100" r="25" class="node node-active" />
                <text x="50" y="100" class="icon-text">💻</text>
                <text x="50" y="145" class="node-label node-label-active">Client</text>
                
                <!-- IGW Node -->
                <circle cx="180" cy="100" r="25" class="node node-active" />
                <text x="180" y="100" class="icon-text">🌐</text>
                <text x="180" y="145" class="node-label node-label-active">Internet GW</text>
                
                <!-- ALB Node -->
                <circle cx="310" cy="100" r="25" class="node node-active" />
                <text x="310" y="100" class="icon-text">⚖️</text>
                <text x="310" y="145" class="node-label node-label-active">Load Balancer</text>
                
                <!-- Instance A Node -->
                <circle cx="480" cy="50" r="22" class="node {class_node_a}" />
                <text x="480" y="50" class="icon-text">🖥️</text>
                <text x="480" y="88" class="node-label {class_label_a}">Instance A (Subnet 1)</text>
                
                <!-- Instance B Node -->
                <circle cx="480" cy="150" r="22" class="node {class_node_b}" />
                <text x="480" y="150" class="icon-text">🖥️</text>
                <text x="480" y="188" class="node-label {class_label_b}">Instance B (Subnet 2)</text>
            </svg>
        </div>

        <div class="info-grid">
            <div class="info-card">
                <div class="info-label">Active Target Server</div>
                <div class="info-value">{instance_name}</div>
                <div class="active-badge"><span class="pulse-dot"></span>Handling Request</div>
            </div>
            
            <div class="info-card">
                <div class="info-label">Instance Hostname</div>
                <div class="info-value mono">{hostname}</div>
            </div>
            
            <div class="info-card">
                <div class="info-label">Instance Local IP</div>
                <div class="info-value mono">{local_ip}</div>
            </div>
            
            <div class="info-card">
                <div class="info-label">Your Client IP</div>
                <div class="info-value mono">{client_ip}</div>
            </div>
        </div>
        
        <div class="headers-section">
            <div class="headers-title">Incoming Request HTTP Headers</div>
            <pre>{headers_str}</pre>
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
