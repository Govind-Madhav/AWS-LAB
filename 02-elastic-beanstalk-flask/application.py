from flask import Flask, jsonify, request, render_template_string
import os
import sys
import platform
from datetime import datetime

# EB looks for 'application' callable by default
application = Flask(__name__)

# Track startup time for uptime calculation
START_TIME = datetime.now()

@application.route('/')
def hello_world():
    # If the user requests JSON (e.g. via curl), return JSON metadata
    if request.accept_mimetypes.accept_json and not request.accept_mimetypes.accept_html:
        return jsonify({
            "status": "success",
            "message": "Hello from Python Flask deployed on AWS Elastic Beanstalk!",
            "developer": {
                "name": "Govind Madhav",
                "location": "Bengaluru, India",
                "github": "github.com/Govind-Madhav",
                "email": "govindmadhav.work@gmail.com"
            },
            "platform": {
                "python_version": platform.python_version(),
                "os": platform.system(),
                "release": platform.release()
            },
            "environment": {
                "eb_env": os.environ.get("PARAM1", "Not configured"),
                "flask_env": os.environ.get("FLASK_ENV", "production")
            }
        })

    # Render a premium glassmorphic dark mode dashboard for browser requests
    uptime = str(datetime.now() - START_TIME).split('.')[0]
    
    # Hide sensitive env variables
    safe_env = {}
    for key, value in os.environ.items():
        if any(secret in key.lower() for secret in ['key', 'secret', 'password', 'token', 'auth']):
            safe_env[key] = "********"
        else:
            safe_env[key] = value

    html_template = """<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Govind Madhav | Developer Console</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Outfit:wght@300;400;500;600;700;800&family=JetBrains+Mono:wght@400;500&display=swap" rel="stylesheet">
    <style>
        :root {
            --bg-gradient: radial-gradient(circle at 50% 0%, #0d1b3e 0%, #030712 100%);
            --card-bg: rgba(255, 255, 255, 0.02);
            --card-border: rgba(255, 255, 255, 0.06);
            --text-primary: #f3f4f6;
            --text-secondary: #9ca3af;
            --accent-purple: #c084fc;
            --accent-blue: #38bdf8;
            --success: #34d399;
            --glow-purple: 0 0 25px rgba(192, 132, 252, 0.12);
            --glow-blue: 0 0 25px rgba(56, 189, 248, 0.12);
        }

        body {
            font-family: 'Outfit', sans-serif;
            background: var(--bg-gradient);
            color: var(--text-primary);
            margin: 0;
            padding: 40px 20px;
            min-height: 100vh;
            display: flex;
            flex-direction: column;
            align-items: center;
            box-sizing: border-box;
        }

        .container {
            max-width: 1000px;
            width: 100%;
            display: flex;
            flex-direction: column;
            gap: 25px;
        }

        header {
            display: flex;
            justify-content: space-between;
            align-items: center;
            border-bottom: 1px solid var(--card-border);
            padding-bottom: 20px;
            animation: fadeIn 0.5s ease-out;
        }

        .title-group h1 {
            font-size: 2.2rem;
            font-weight: 800;
            margin: 0;
            background: linear-gradient(135deg, var(--accent-blue), var(--accent-purple));
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
        }

        .title-group p {
            color: var(--text-secondary);
            margin: 5px 0 0 0;
            font-size: 0.95rem;
        }

        /* Navigation Tabs */
        .nav-tabs {
            display: flex;
            gap: 10px;
            background: rgba(255, 255, 255, 0.03);
            padding: 5px;
            border-radius: 12px;
            border: 1px solid var(--card-border);
            margin-bottom: 5px;
            width: fit-content;
        }

        .tab-btn {
            background: transparent;
            border: none;
            color: var(--text-secondary);
            padding: 10px 20px;
            font-size: 0.95rem;
            font-weight: 600;
            cursor: pointer;
            border-radius: 8px;
            transition: all 0.2s ease;
            display: flex;
            align-items: center;
            gap: 8px;
        }

        .tab-btn:hover {
            color: var(--text-primary);
            background: rgba(255, 255, 255, 0.02);
        }

        .tab-btn.active {
            color: var(--text-primary);
            background: rgba(255, 255, 255, 0.08);
            box-shadow: 0 4px 12px rgba(0, 0, 0, 0.2);
        }

        .tab-content {
            animation: slideIn 0.4s ease-out;
        }

        /* Resume Styling */
        .profile-card {
            background: var(--card-bg);
            border: 1px solid var(--card-border);
            border-radius: 24px;
            padding: 35px;
            box-shadow: var(--glow-blue);
            margin-bottom: 25px;
            display: flex;
            flex-direction: column;
            gap: 20px;
        }

        .profile-header {
            display: flex;
            justify-content: space-between;
            align-items: flex-start;
            flex-wrap: wrap;
            gap: 20px;
        }

        .profile-info h2 {
            font-size: 2.6rem;
            font-weight: 800;
            margin: 0;
            letter-spacing: -0.5px;
        }

        .profile-info .subtitle {
            font-size: 1.2rem;
            color: var(--accent-blue);
            font-weight: 600;
            margin: 8px 0 0 0;
        }

        .profile-contacts {
            display: flex;
            flex-wrap: wrap;
            gap: 15px;
            font-size: 0.9rem;
            color: var(--text-secondary);
        }

        .profile-contacts a {
            color: var(--accent-purple);
            text-decoration: none;
            font-weight: 500;
            transition: color 0.2s;
        }

        .profile-contacts a:hover {
            color: var(--accent-blue);
            text-decoration: underline;
        }

        .section-title {
            font-size: 1.4rem;
            font-weight: 700;
            color: var(--accent-blue);
            border-left: 4px solid var(--accent-purple);
            padding-left: 12px;
            margin-top: 0;
            margin-bottom: 15px;
        }

        .summary-text {
            color: var(--text-secondary);
            font-size: 1.05rem;
            line-height: 1.6;
            margin: 0;
        }

        /* Skills Grid */
        .skills-grid {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(280px, 1fr));
            gap: 15px;
            margin-bottom: 25px;
        }

        .skill-category {
            background: var(--card-bg);
            border: 1px solid var(--card-border);
            border-radius: 16px;
            padding: 20px;
            transition: all 0.3s ease;
        }

        .skill-category:hover {
            transform: translateY(-2px);
            border-color: rgba(56, 189, 248, 0.2);
            box-shadow: var(--glow-blue);
        }

        .skill-category h4 {
            margin: 0 0 12px 0;
            font-size: 1rem;
            text-transform: uppercase;
            letter-spacing: 0.5px;
            color: var(--accent-purple);
        }

        .tags {
            display: flex;
            flex-wrap: wrap;
            gap: 8px;
        }

        .tag {
            background: rgba(255, 255, 255, 0.04);
            border: 1px solid rgba(255, 255, 255, 0.06);
            color: var(--text-primary);
            padding: 5px 12px;
            border-radius: 8px;
            font-size: 0.85rem;
            font-family: 'JetBrains Mono', monospace;
        }

        /* Projects List */
        .projects-list {
            display: flex;
            flex-direction: column;
            gap: 20px;
            margin-bottom: 25px;
        }

        .project-card {
            background: var(--card-bg);
            border: 1px solid var(--card-border);
            border-radius: 20px;
            padding: 25px;
            transition: all 0.3s ease;
        }

        .project-card:hover {
            transform: translateY(-2px);
            border-color: rgba(192, 132, 252, 0.2);
            box-shadow: var(--glow-purple);
        }

        .project-header {
            display: flex;
            justify-content: space-between;
            align-items: center;
            flex-wrap: wrap;
            gap: 10px;
            margin-bottom: 12px;
        }

        .project-title {
            font-size: 1.25rem;
            font-weight: 700;
            margin: 0;
        }

        .project-github {
            color: var(--accent-blue);
            text-decoration: none;
            font-size: 0.9rem;
            font-weight: 600;
            display: flex;
            align-items: center;
            gap: 5px;
        }

        .project-github:hover {
            color: var(--accent-purple);
            text-decoration: underline;
        }

        .project-tech {
            display: flex;
            flex-wrap: wrap;
            gap: 8px;
            margin-bottom: 15px;
        }

        .project-tech .tag {
            background: rgba(56, 189, 248, 0.06);
            border-color: rgba(56, 189, 248, 0.15);
            color: var(--accent-blue);
        }

        .project-bullets {
            margin: 0;
            padding-left: 20px;
            color: var(--text-secondary);
            font-size: 0.95rem;
            line-height: 1.6;
        }

        .project-bullets li {
            margin-bottom: 8px;
        }

        /* Education, Certs and Leadership */
        .two-column {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 20px;
            margin-bottom: 25px;
        }

        @media (max-width: 768px) {
            .two-column {
                grid-template-columns: 1fr;
            }
        }

        .timeline-card {
            background: var(--card-bg);
            border: 1px solid var(--card-border);
            border-radius: 20px;
            padding: 25px;
            display: flex;
            flex-direction: column;
            gap: 15px;
        }

        .timeline-item {
            border-bottom: 1px solid var(--card-border);
            padding-bottom: 15px;
        }

        .timeline-item:last-child {
            border-bottom: none;
            padding-bottom: 0;
        }

        .timeline-header {
            display: flex;
            justify-content: space-between;
            font-size: 0.95rem;
            font-weight: 600;
            margin-bottom: 5px;
        }

        .timeline-date {
            color: var(--accent-blue);
            font-family: 'JetBrains Mono', monospace;
        }

        .timeline-title {
            font-size: 1.1rem;
            font-weight: 700;
            margin: 0;
        }

        .timeline-org {
            color: var(--text-secondary);
            font-size: 0.95rem;
            margin: 3px 0 0 0;
        }

        /* Telemetry Console Cards */
        .telemetry-grid {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 20px;
        }

        @media (max-width: 768px) {
            .telemetry-grid {
                grid-template-columns: 1fr;
            }
        }

        .console-card {
            background: var(--card-bg);
            backdrop-filter: blur(12px);
            -webkit-backdrop-filter: blur(12px);
            border: 1px solid var(--card-border);
            border-radius: 20px;
            padding: 24px;
            box-shadow: var(--glow-blue);
        }

        .console-card-title {
            font-size: 1.1rem;
            font-weight: 600;
            color: var(--accent-blue);
            margin-top: 0;
            margin-bottom: 20px;
            display: flex;
            align-items: center;
            gap: 10px;
        }

        .meta-list {
            display: flex;
            flex-direction: column;
            gap: 12px;
        }

        .meta-item {
            display: flex;
            justify-content: space-between;
            align-items: center;
            font-size: 0.95rem;
        }

        .meta-label {
            color: var(--text-secondary);
        }

        .meta-value {
            font-family: 'JetBrains Mono', monospace;
            font-weight: 500;
            background: rgba(255, 255, 255, 0.05);
            padding: 3px 8px;
            border-radius: 6px;
            font-size: 0.85rem;
        }

        .full-width {
            grid-column: 1 / -1;
        }

        .env-table-container {
            max-height: 250px;
            overflow-y: auto;
            border: 1px solid var(--card-border);
            border-radius: 12px;
            background: rgba(0, 0, 0, 0.2);
        }

        .env-table {
            width: 100%;
            border-collapse: collapse;
            font-family: 'JetBrains Mono', monospace;
            font-size: 0.8rem;
            text-align: left;
        }

        .env-table th, .env-table td {
            padding: 10px 14px;
            border-bottom: 1px solid var(--card-border);
        }

        .env-table th {
            background: rgba(0, 0, 0, 0.4);
            color: var(--accent-blue);
            font-weight: 600;
            position: sticky;
            top: 0;
        }

        .env-table tr:last-child td {
            border-bottom: none;
        }

        .env-table td:first-child {
            color: var(--text-secondary);
            font-weight: 500;
        }



        footer {
            margin-top: 20px;
            text-align: center;
            font-size: 0.85rem;
            color: var(--text-secondary);
            animation: fadeIn 1s ease-out;
        }

        footer a {
            color: var(--accent-blue);
            text-decoration: none;
        }

        footer a:hover {
            text-decoration: underline;
        }

        @keyframes pulse {
            0% { transform: scale(0.9); opacity: 0.5; }
            50% { transform: scale(1.1); opacity: 1; }
            100% { transform: scale(0.9); opacity: 0.5; }
        }

        @keyframes fadeIn {
            from { opacity: 0; }
            to { opacity: 1; }
        }

        @keyframes slideIn {
            from { opacity: 0; transform: translateY(12px); }
            to { opacity: 1; transform: translateY(0); }
        }
    </style>
</head>
<body>
    <div class="container">
        <header>
            <div class="title-group">
                <h1>Govind Madhav</h1>
                <p>Developer Console & Portfolio</p>
            </div>

        </header>

        <!-- Navigation Tabs -->
        <div class="nav-tabs">
            <button class="tab-btn active" onclick="switchTab('about')">
                👤 Profile & Resume
            </button>
            <button class="tab-btn" onclick="switchTab('telemetry')">
                📊 AWS Environment Telemetry
            </button>
        </div>

        <!-- Tab 1: Profile & Resume -->
        <div id="about" class="tab-content">
            
            <!-- Bio / Profile -->
            <div class="profile-card">
                <div class="profile-header">
                    <div class="profile-info">
                        <h2>Govind Madhav</h2>
                        <div class="subtitle">Cloud Computing & Full-Stack Developer</div>
                    </div>
                    <div class="profile-contacts">
                        <span>📍 Bengaluru, India</span>
                        <span>📞 +91-9263389844</span>
                        <span>✉️ <a href="mailto:govindmadhav.work@gmail.com">Email</a></span>
                        <span>🌐 <a href="https://github.com/Govind-Madhav" target="_blank">GitHub</a></span>
                        <span>🔗 <a href="https://linkedin.com" target="_blank">LinkedIn</a></span>
                    </div>
                </div>
                
                <h3 class="section-title">Professional Summary</h3>
                <p class="summary-text">
                    MCA student specializing in Cloud Computing with experience building distributed systems, digital platforms, and applied AI solutions. Skilled in backend architecture, event-driven systems, and full-stack development using modern cloud-native technologies. Experienced in coordinating student initiatives and technical events, with interest in building technology platforms that enable collaboration between academia and industry.
                </p>
            </div>

            <!-- Skills Categories -->
            <h3 class="section-title">Technical Skills</h3>
            <div class="skills-grid">
                <div class="skill-category">
                    <h4>Backend & Design</h4>
                    <div class="tags">
                        <span class="tag">Java</span>
                        <span class="tag">Spring Boot</span>
                        <span class="tag">Node.js</span>
                        <span class="tag">Express.js</span>
                        <span class="tag">REST API Design</span>
                    </div>
                </div>
                <div class="skill-category">
                    <h4>Frontend & Styling</h4>
                    <div class="tags">
                        <span class="tag">React.js</span>
                        <span class="tag">Vite</span>
                        <span class="tag">JavaScript (ES6+)</span>
                        <span class="tag">TypeScript</span>
                        <span class="tag">Tailwind CSS</span>
                    </div>
                </div>
                <div class="skill-category">
                    <h4>Databases & Caching</h4>
                    <div class="tags">
                        <span class="tag">PostgreSQL</span>
                        <span class="tag">MySQL</span>
                        <span class="tag">Redis</span>
                        <span class="tag">SQLite</span>
                    </div>
                </div>
                <div class="skill-category">
                    <h4>Security & Network</h4>
                    <div class="tags">
                        <span class="tag">JWT Auth</span>
                        <span class="tag">RBAC</span>
                        <span class="tag">Session Management</span>
                        <span class="tag">Network Security</span>
                    </div>
                </div>
                <div class="skill-category">
                    <h4>AI / ML Engineering</h4>
                    <div class="tags">
                        <span class="tag">Python</span>
                        <span class="tag">PyTorch</span>
                        <span class="tag">CNN</span>
                        <span class="tag">Vision Transformers</span>
                        <span class="tag">FastAPI</span>
                        <span class="tag">Scikit-learn</span>
                    </div>
                </div>
                <div class="skill-category">
                    <h4>Tools & Cloud</h4>
                    <div class="tags">
                        <span class="tag">Git & GitHub</span>
                        <span class="tag">Apache Kafka</span>
                        <span class="tag">Firebase</span>
                        <span class="tag">Docker</span>
                        <span class="tag">Postman</span>
                        <span class="tag">Drizzle ORM</span>
                    </div>
                </div>
            </div>

            <!-- Projects -->
            <h3 class="section-title">Featured Projects</h3>
            <div class="projects-list">
                
                <div class="project-card">
                    <div class="project-header">
                        <h4 class="project-title">Titan Arena – Distributed Esports Tournament Platform</h4>
                        <a href="https://github.com/Govind-Madhav/Titan-Arena-Project" class="project-github" target="_blank">🔗 GitHub</a>
                    </div>
                    <div class="project-tech">
                        <span class="tag">Spring Boot</span>
                        <span class="tag">Node.js</span>
                        <span class="tag">React</span>
                        <span class="tag">PostgreSQL</span>
                        <span class="tag">Redis</span>
                        <span class="tag">Apache Kafka</span>
                        <span class="tag">Docker</span>
                    </div>
                    <ul class="project-bullets">
                        <li>Designed and implemented a distributed esports tournament platform supporting automated match orchestration, player rankings, and tournament lifecycle management.</li>
                        <li>Architected an event-driven backend using Apache Kafka to process system events such as match completion, wallet transactions, and tournament updates.</li>
                        <li>Built a dedicated Java/Spring Boot bracket engine to compute tournament progress independently from the user API for improved scalability.</li>
                        <li>Developed a Node.js gateway API handling authentication, REST routing, and PostgreSQL persistence with Redis-based session and leaderboard caching.</li>
                        <li>Implemented an internal wallet ledger system for secure prize distribution, transaction tracking, and dispute resolution.</li>
                    </ul>
                </div>

                <div class="project-card">
                    <div class="project-header">
                        <h4 class="project-title">AuthKernel – Headless Authentication Engine</h4>
                        <a href="https://github.com/Govind-Madhav/AuthCore" class="project-github" target="_blank">🔗 GitHub</a>
                    </div>
                    <div class="project-tech">
                        <span class="tag">Node.js</span>
                        <span class="tag">Express.js</span>
                        <span class="tag">TypeScript</span>
                        <span class="tag">Drizzle ORM</span>
                        <span class="tag">SQLite</span>
                    </div>
                    <ul class="project-bullets">
                        <li>Built a modular headless authentication engine separating identity verification from authorization policy logic.</li>
                        <li>Implemented secure authentication flows using JWT access tokens, refresh tokens, and session rotation with multi-device session support.</li>
                        <li>Designed a database-agnostic Storage Adapter Pattern allowing authentication across different backends (SQLite, MongoDB, PostgreSQL, Redis).</li>
                        <li>Developed flexible authorization through dynamic claims and policy resolvers supporting RBAC and attribute-based access control models.</li>
                    </ul>
                </div>

                <div class="project-card">
                    <div class="project-header">
                        <h4 class="project-title">Infinity Merge – Privacy-First PDF Processing Tool</h4>
                        <a href="https://github.com/Govind-Madhav/Pdf-editor" class="project-github" target="_blank">🔗 GitHub</a>
                    </div>
                    <div class="project-tech">
                        <span class="tag">React</span>
                        <span class="tag">Vite</span>
                        <span class="tag">pdf-lib</span>
                        <span class="tag">pdfjs-dist</span>
                        <span class="tag">Framer Motion</span>
                        <span class="tag">Tailwind CSS</span>
                    </div>
                    <ul class="project-bullets">
                        <li>Developed a privacy-focused browser-based PDF processing tool supporting merging, splitting, compression, and annotation.</li>
                        <li>Implemented client-side document processing using pdf-lib and pdfjs-dist to ensure files remain entirely on the user device.</li>
                        <li>Offloaded heavy operations to Web Workers to maintain responsive UI during large file processing.</li>
                        <li>Implemented Progressive Web App (PWA) support enabling offline usage and installable desktop experience.</li>
                    </ul>
                </div>

                <div class="project-card">
                    <div class="project-header">
                        <h4 class="project-title">AI-Assisted Lung Cancer Detection System (Work in Progress)</h4>
                        <a href="https://github.com/Govind-Madhav/Lung-cancer-detection-using-AI" class="project-github" target="_blank">🔗 GitHub</a>
                    </div>
                    <div class="project-tech">
                        <span class="tag">Python</span>
                        <span class="tag">FastAPI</span>
                        <span class="tag">PyTorch</span>
                        <span class="tag">React</span>
                        <span class="tag">SQLite</span>
                    </div>
                    <ul class="project-bullets">
                        <li>Developing a full-stack AI system for lung cancer detection using CT scan datasets (NLST-New-Lesion-LongCT).</li>
                        <li>Implementing hybrid CNN-RNN models for cancer classification and Vision Transformers for tumor staging analysis.</li>
                        <li>Building a FastAPI backend including inference engine, model registry, audit logging, and privacy-aware data handling.</li>
                        <li>Designing explainable AI pipelines using Grad-CAM and attention visualization for model interpretability.</li>
                    </ul>
                </div>

            </div>

            <!-- Two Column section for Education, Certs and Leadership -->
            <div class="two-column">
                <div class="timeline-card">
                    <h3 class="section-title" style="border-color: var(--accent-blue);">Education</h3>
                    <div class="timeline-item">
                        <div class="timeline-header">
                            <span class="timeline-title">Master of Computer Applications (MCA)</span>
                            <span class="timeline-date">2025 – Present</span>
                        </div>
                        <div class="timeline-org">Jain (Deemed-to-be) University, Bengaluru</div>
                        <div style="font-size: 0.9rem; color: var(--text-secondary); margin-top: 5px;">Specialization: Cloud Computing</div>
                    </div>
                    <div class="timeline-item">
                        <div class="timeline-header">
                            <span class="timeline-title">Bachelor of Computer Applications (BCA)</span>
                            <span class="timeline-date">2022 – 2025</span>
                        </div>
                        <div class="timeline-org">Uttaranchal University, Dehradun</div>
                    </div>
                </div>

                <div class="timeline-card">
                    <h3 class="section-title" style="border-color: var(--accent-purple);">Certifications</h3>
                    <ul class="project-bullets" style="padding-left: 15px;">
                        <li><strong>CompTIA Network+</strong> — CompTIA</li>
                        <li><strong>AI Tool Mastery</strong> — be10x</li>
                        <li><strong>Effective Prompt Engineering</strong> — be10x</li>
                    </ul>
                    
                    <h3 class="section-title" style="border-color: var(--accent-blue); margin-top: 15px;">Core Competencies</h3>
                    <div class="tags" style="gap: 6px;">
                        <span class="tag">Distributed Systems</span>
                        <span class="tag">Event-Driven Architecture</span>
                        <span class="tag">Cloud-Native Development</span>
                        <span class="tag">Backend System Design</span>
                        <span class="tag">Authentication Infrastructure</span>
                        <span class="tag">Digital Platform Development</span>
                        <span class="tag">Technical Event Coordination</span>
                        <span class="tag">Problem Solving</span>
                    </div>
                </div>
            </div>
            
            <!-- Leadership & Engagement -->
            <div class="profile-card">
                <h3 class="section-title" style="border-color: var(--accent-purple);">Leadership & Engagement</h3>
                <ul class="project-bullets" style="padding-left: 20px;">
                    <li><strong>Event Management & Logistics Coordinator – IT Utsav 2.0</strong>: Coordinated logistics, scheduling, and participant flow for technical competitions; assisted with venue setup and operational planning.</li>
                    <li><strong>Head Student Coordinator – IT Utsav 3.0</strong>: Led the student coordination team responsible for organizing the college technical festival, managing event planning, and designing digital promotional materials.</li>
                    <li><strong>Technical Event Operations – Conferences & Institutional Events</strong>: Supported technical operations for university conferences, managed auditorium control-room operations, and handled audio/visual technical support.</li>
                </ul>
            </div>

        </div>

        <!-- Tab 2: AWS Environment Telemetry -->
        <div id="telemetry" class="tab-content" style="display: none;">
            <div class="telemetry-grid">
                <!-- Server telemetry -->
                <div class="console-card">
                    <h3 class="console-card-title">🖥️ Server Information</h3>
                    <div class="meta-list">
                        <div class="meta-item">
                            <span class="meta-label">Python Version</span>
                            <span class="meta-value">{{ python_version }}</span>
                        </div>
                        <div class="meta-item">
                            <span class="meta-label">OS Platform</span>
                            <span class="meta-value">{{ platform_os }}</span>
                        </div>
                        <div class="meta-item">
                            <span class="meta-label">Release Version</span>
                            <span class="meta-value">{{ platform_release }}</span>
                        </div>
                        <div class="meta-item">
                            <span class="meta-label">Uptime</span>
                            <span class="meta-value">{{ uptime }}</span>
                        </div>
                    </div>
                </div>

                <!-- Request telemetry -->
                <div class="console-card">
                    <h3 class="console-card-title">🔌 Connection Telemetry</h3>
                    <div class="meta-list">
                        <div class="meta-item">
                            <span class="meta-label">Client IP Address</span>
                            <span class="meta-value">{{ client_ip }}</span>
                        </div>
                        <div class="meta-item">
                            <span class="meta-label">HTTP Method</span>
                            <span class="meta-value">{{ request_method }}</span>
                        </div>
                        <div class="meta-item">
                            <span class="meta-label">Response Protocol</span>
                            <span class="meta-value">{{ request_protocol }}</span>
                        </div>
                        <div class="meta-item">
                            <span class="meta-label">Response Time (UTC)</span>
                            <span class="meta-value">{{ timestamp }}</span>
                        </div>
                    </div>
                </div>

                <!-- Environment variables -->
                <div class="console-card full-width">
                    <h3 class="console-card-title">⚙️ Environment Variables</h3>
                    <div class="env-table-container">
                        <table class="env-table">
                            <thead>
                                <tr>
                                    <th>Variable Name</th>
                                    <th>Value</th>
                                </tr>
                            </thead>
                            <tbody>
                                {% for key, val in env_vars.items() | sort %}
                                <tr>
                                    <td>{{ key }}</td>
                                    <td>{{ val }}</td>
                                </tr>
                                {% endfor %}
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>
        </div>
    </div>

    <!-- Tab switcher JS -->
    <script>
        function switchTab(tabId) {
            // Hide all tab contents
            document.querySelectorAll('.tab-content').forEach(el => {
                el.style.display = 'none';
            });
            // Deactivate all tab buttons
            document.querySelectorAll('.tab-btn').forEach(el => {
                el.classList.remove('active');
            });
            // Show target tab content
            document.getElementById(tabId).style.display = 'block';
            // Activate current tab button
            event.currentTarget.classList.add('active');
        }
    </script>
</body>
</html>
"""
    return render_template_string(
        html_template,
        python_version=platform.python_version(),
        platform_os=platform.system(),
        platform_release=platform.release(),
        uptime=uptime,
        client_ip=request.remote_addr,  
        request_method=request.method,
        request_protocol=request.environ.get('SERVER_PROTOCOL'),
        timestamp=datetime.utcnow().strftime('%Y-%m-%d %H:%M:%S'),
        env_vars=safe_env
    )

@application.route('/health')
def health_check():
    return jsonify({"status": "healthy"}), 200

if __name__ == '__main__':
    # Running locally
    application.run(host='0.0.0.0', port=5000, debug=True)


