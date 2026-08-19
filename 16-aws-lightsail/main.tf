# ==============================================================================
# AWS Lab 16: AWS Lightsail 2-Player Tic-Tac-Toe App Deployment
# ==============================================================================

terraform {
  required_version = ">= 1.0.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
  }
}

provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile
}

# ------------------------------------------------------------------------------
# 1. SSH Key Pair Allocation
# ------------------------------------------------------------------------------

resource "tls_private_key" "lightsail_key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "aws_lightsail_key_pair" "app_key_pair" {
  name       = "${var.app_name}-key"
  public_key = tls_private_key.lightsail_key.public_key_openssh
}

# ------------------------------------------------------------------------------
# 2. Lightsail Compute Instance with User Data Bootstrap
# ------------------------------------------------------------------------------

resource "aws_lightsail_instance" "app_instance" {
  name              = "${var.app_name}-instance"
  availability_zone = "${var.aws_region}a"
  blueprint_id      = var.blueprint_id
  bundle_id         = var.bundle_id
  key_pair_name     = aws_lightsail_key_pair.app_key_pair.name

  user_data = <<-EOF
              #!/bin/bash
              set -e
              
              # Update packages and install Docker & Python
              apt-get update -y
              apt-get install -y docker.io python3-pip git curl
              
              systemctl start docker
              systemctl enable docker

              # Create app directory
              mkdir -p /opt/tictactoe
              cd /opt/tictactoe

              # Write requirements.txt
              cat << 'REQ' > requirements.txt
              Flask==3.0.0
              gunicorn==21.2.0
              REQ

              # Write application.py
              cat << 'APP' > application.py
              from flask import Flask, jsonify, request, render_template_string
              import os, platform, socket
              from datetime import datetime

              application = Flask(__name__)
              START_TIME = datetime.now()

              @application.route('/health', methods=['GET'])
              def health_check():
                  return jsonify({
                      "status": "healthy",
                      "service": "aws-lightsail-tic-tac-toe",
                      "timestamp": datetime.utcnow().isoformat(),
                      "hostname": socket.gethostname()
                  }), 200

              @application.route('/')
              def index():
                  if request.accept_mimetypes.accept_json and not request.accept_mimetypes.accept_html:
                      return jsonify({
                          "service": "AWS Lightsail Tic-Tac-Toe Web App",
                          "status": "online",
                          "developer": {"name": "Govind Madhav", "github": "github.com/Govind-Madhav"},
                          "aws_environment": {"service": "AWS Lightsail", "region": "${var.aws_region}", "hostname": socket.gethostname()}
                      })
                  uptime = str(datetime.now() - START_TIME).split('.')[0]
                  hostname = socket.gethostname()
                  aws_region = "${var.aws_region}"
                  return render_template_string('''<!DOCTYPE html>
              <html lang="en">
              <head>
                  <meta charset="UTF-8">
                  <meta name="viewport" content="width=device-width, initial-scale=1.0">
                  <title>AWS Lightsail | 2-Player Tic-Tac-Toe</title>
                  <link href="https://fonts.googleapis.com/css2?family=Outfit:wght@300;400;600;800&family=JetBrains+Mono:wght@400;500&display=swap" rel="stylesheet">
                  <style>
                      :root { --bg: #030712; --card: rgba(255,255,255,0.04); --accent-x: #a855f7; --accent-o: #06b6d4; }
                      body { font-family: 'Outfit', sans-serif; background: radial-gradient(circle at 50% 0%, #1e1b4b 0%, #030712 100%); color: #f3f4f6; min-height: 100vh; display: flex; flex-direction: column; align-items: center; justify-content: space-between; padding: 30px 20px; box-sizing: border-box; }
                      .container { max-width: 500px; width: 100%; display: flex; flex-direction: column; align-items: center; gap: 20px; text-align: center; }
                      .badge { padding: 6px 14px; border-radius: 99px; background: rgba(168,85,247,0.15); border: 1px solid rgba(168,85,247,0.4); color: #a855f7; font-weight: 700; letter-spacing: 1px; }
                      h1 { font-size: 2.2rem; font-weight: 800; margin: 8px 0; }
                      .scoreboard { display: grid; grid-template-columns: repeat(3, 1fr); gap: 10px; width: 100%; background: var(--card); border: 1px solid rgba(255,255,255,0.08); padding: 16px; border-radius: 16px; }
                      .score-box { padding: 8px; border-radius: 8px; background: rgba(255,255,255,0.02); }
                      .score-val { font-size: 1.5rem; font-weight: 800; font-family: 'JetBrains Mono', monospace; }
                      .turn-banner { width: 100%; padding: 12px; border-radius: 12px; background: var(--card); border: 1px solid rgba(255,255,255,0.08); font-size: 1.1rem; font-weight: 600; }
                      .board { display: grid; grid-template-columns: repeat(3, 1fr); gap: 10px; width: 100%; aspect-ratio: 1/1; background: var(--card); border: 1px solid rgba(255,255,255,0.08); padding: 16px; border-radius: 20px; }
                      .cell { background: rgba(255,255,255,0.03); border: 1px solid rgba(255,255,255,0.08); border-radius: 14px; display: flex; align-items: center; justify-content: center; font-size: 3rem; font-weight: 800; cursor: pointer; user-select: none; transition: 0.2s; }
                      .cell:hover:not(.taken) { background: rgba(255,255,255,0.08); transform: translateY(-2px); }
                      .cell.x { color: var(--accent-x); text-shadow: 0 0 15px rgba(168,85,247,0.5); }
                      .cell.o { color: var(--accent-o); text-shadow: 0 0 15px rgba(6,182,212,0.5); }
                      .cell.win { background: rgba(255,255,255,0.15); }
                      .controls { display: flex; gap: 10px; width: 100%; }
                      .btn { flex: 1; padding: 12px; border-radius: 10px; border: none; background: #a855f7; color: #fff; font-weight: 700; cursor: pointer; transition: 0.2s; }
                      .btn:hover { opacity: 0.9; transform: translateY(-2px); }
                      .btn-sec { background: rgba(255,255,255,0.08); border: 1px solid rgba(255,255,255,0.1); }
                      footer { width: 100%; max-width: 500px; padding: 12px 18px; border-radius: 12px; background: var(--card); border: 1px solid rgba(255,255,255,0.08); display: grid; grid-template-columns: 1fr 1fr; gap: 8px; font-size: 0.8rem; color: #9ca3af; text-align: left; }
                  </style>
              </head>
              <body>
                  <div class="container">
                      <div>
                          <span class="badge">⚡ AWS LIGHTSAIL</span>
                          <h1>Tic Tac Toe</h1>
                          <p style="color:#9ca3af;">2-Player Battle</p>
                      </div>
                      <div class="scoreboard">
                          <div class="score-box"><div style="color:#9ca3af;font-size:0.75rem;">PLAYER X</div><div class="score-val" style="color:#a855f7" id="sx">0</div></div>
                          <div class="score-box"><div style="color:#9ca3af;font-size:0.75rem;">TIES</div><div class="score-val" style="color:#f59e0b" id="st">0</div></div>
                          <div class="score-box"><div style="color:#9ca3af;font-size:0.75rem;">PLAYER O</div><div class="score-val" style="color:#06b6d4" id="so">0</div></div>
                      </div>
                      <div class="turn-banner" id="tb">Turn: <span style="color:#a855f7">Player X</span></div>
                      <div class="board" id="bd">
                          <div class="cell" onclick="m(0)"></div><div class="cell" onclick="m(1)"></div><div class="cell" onclick="m(2)"></div>
                          <div class="cell" onclick="m(3)"></div><div class="cell" onclick="m(4)"></div><div class="cell" onclick="m(5)"></div>
                          <div class="cell" onclick="m(6)"></div><div class="cell" onclick="m(7)"></div><div class="cell" onclick="m(8)"></div>
                      </div>
                      <div class="controls">
                          <button class="btn" onclick="rg()">🔄 Next Round</button>
                          <button class="btn btn-sec" onclick="rs()">🧹 Reset Scores</button>
                      </div>
                  </div>
                  <footer>
                      <div><span style="color:#6b7280;font-size:0.7rem;display:block;">HOST INSTANCE</span><span style="color:#fff;font-family:monospace;">''' + hostname + '''</span></div>
                      <div><span style="color:#6b7280;font-size:0.7rem;display:block;">AWS REGION</span><span style="color:#fff;font-family:monospace;">''' + aws_region + '''</span></div>
                  </footer>
                  <script>
                      let b=Array(9).fill(''), p='X', act=true, sc={X:0,O:0,T:0};
                      const win=[[0,1,2],[3,4,5],[6,7,8],[0,3,6],[1,4,7],[2,5,8],[0,4,8],[2,4,6]];
                      const els=document.querySelectorAll('.cell');
                      function m(i){
                          if(b[i]!==''||!act)return;
                          b[i]=p; els[i].textContent=p; els[i].classList.add('taken',p.toLowerCase());
                          chk();
                      }
                      function chk(){
                          let w=false, combo=null;
                          for(let c of win){ if(b[c[0]]&&b[c[0]]===b[c[1]]&&b[c[0]]===b[c[2]]){ w=true; combo=c; break; } }
                          if(w){ act=false; combo.forEach(idx=>els[idx].classList.add('win')); sc[p]++; up(); document.getElementById('tb').innerHTML='🎉 Player <span style="color:' + (p==='X'?'#a855f7':'#06b6d4') + '">' + p + '</span> Wins!'; return; }
                          if(!b.includes('')){ act=false; sc.T++; up(); document.getElementById('tb').innerHTML='🤝 Draw!'; return; }
                          p=p==='X'?'O':'X';
                          document.getElementById('tb').innerHTML='Turn: <span style="color:' + (p==='X'?'#a855f7':'#06b6d4') + '">Player ' + p + '</span>';
                      }
                      function up(){ document.getElementById('sx').textContent=sc.X; document.getElementById('so').textContent=sc.O; document.getElementById('st').textContent=sc.T; }
                      function rg(){ b=Array(9).fill(''); act=true; p='X'; els.forEach(e=>{e.textContent='';e.className='cell';}); document.getElementById('tb').innerHTML='Turn: <span style="color:#a855f7">Player X</span>'; }
                      function rs(){ sc={X:0,O:0,T:0}; up(); rg(); }
                  </script>
              </body>
              </html>''')

              if __name__ == '__main__':
                  application.run(host='0.0.0.0', port=80)
              APP

              # Build & run Docker container
              cat << 'DOCKER' > Dockerfile
              FROM python:3.11-slim
              WORKDIR /app
              COPY requirements.txt .
              RUN pip install --no-cache-dir -r requirements.txt
              COPY application.py .
              EXPOSE 80
              CMD ["gunicorn", "--bind", "0.0.0.0:80", "application:application"]
              DOCKER

              docker build -t lightsail-tictactoe .
              docker run -d --name tictactoe-app --restart always -p 80:80 lightsail-tictactoe
              EOF

  tags = {
    Name = "${var.app_name}-instance"
  }
}

# ------------------------------------------------------------------------------
# 3. Firewall Configuration (Public Ports)
# ------------------------------------------------------------------------------

resource "aws_lightsail_instance_public_ports" "firewall" {
  instance_name = aws_lightsail_instance.app_instance.name

  port_info {
    protocol  = "tcp"
    from_port = 80
    to_port   = 80
  }

  port_info {
    protocol  = "tcp"
    from_port = 22
    to_port   = 22
  }
}

# ------------------------------------------------------------------------------
# 4. Static IP Allocation & Attachment
# ------------------------------------------------------------------------------

resource "aws_lightsail_static_ip" "static_ip" {
  name = "${var.app_name}-static-ip"
}

resource "aws_lightsail_static_ip_attachment" "static_ip_attach" {
  static_ip_name = aws_lightsail_static_ip.static_ip.name
  instance_name  = aws_lightsail_instance.app_instance.name
}
