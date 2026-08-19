ny oblject in s3 for fargate 

# AWS Lab 16: AWS Lightsail 2-Player Tic-Tac-Toe Web App

This lab configures an **AWS Lightsail instance** with a **Static Public IP**, configured firewall ports, and automated container bootstrapping that runs a **Python Flask 2-Player Tic-Tac-Toe web application**.

---

## 🏛️ Architecture Overview

```mermaid
graph TD
    User([User Browser]) -->|HTTP Port 80| StaticIP[Lightsail Static IP]
    StaticIP --> Instance[Lightsail Instance: Ubuntu 22.04]
    subgraph LightsailInstance [AWS Lightsail Instance]
        Firewall[Firewall: Port 80 HTTP, Port 22 SSH]
        Container[Docker Container: lightsail-tictactoe]
        Firewall --> Container
        Container --> App[application.py: Python Flask]
    end
```

---

## 📁 Application Components

* `application.py`: Standalone Python Flask app featuring an interactive 2-Player Tic-Tac-Toe game, scoreboard, system metrics, and `/health` route.
* `Dockerfile`: Container build file exposing port 80 and running `application.py` via `gunicorn`.
* `requirements.txt`: Python package requirements (`flask`, `gunicorn`).

---

## 🚀 Deployment & Operation Guide

### Step 1: Instance Launch & Container Bootstrap

When the AWS Lightsail instance boots, the automated startup script performs the following tasks:

1. Installs system updates, Docker engine, and Python utilities.
2. Packages `application.py` and builds the `lightsail-tictactoe` Docker container image.
3. Launches the web application container on Port 80 (`HTTP`).
4. Attaches a persistent Static Public IP to the Lightsail instance.

### Step 2: Accessing the Application

Wait ~1 minute after instance creation for the startup container script to complete. Then open the static IP in your browser:

```
http://<STATIC_PUBLIC_IP>
```

---

## 🧪 Verification & Testing

* **Web UI**: Open `http://<STATIC_PUBLIC_IP>` in your browser to play the 2-Player Tic-Tac-Toe game!
* **Health Check Endpoint**: `curl http://<STATIC_PUBLIC_IP>/health`
* **JSON API Mode**: `curl -H "Accept: application/json" http://<STATIC_PUBLIC_IP>/`
