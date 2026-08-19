# AWS Lab 15: ECS Fargate 2-Player Tic-Tac-Toe Web App

This lab deploys a serverless **AWS ECS Fargate** cluster running a custom **Python Flask 2-Player Tic-Tac-Toe web application** behind an **Application Load Balancer (ALB)** with an **Amazon ECR repository** for container image storage.

---

## 🏛️ Architecture Overview

```mermaid
graph TD
    User([User Browser]) -->|HTTP Port 80| ALB[Application Load Balancer]
    ALB -->|Target Group Port 80| FargateService[ECS Fargate Service]
    subgraph VPC [AWS VPC 10.15.0.0/16]
        subgraph PublicSubnet1 [Public Subnet 1]
            ALB
        end
        subgraph PublicSubnet2 [Public Subnet 2]
            FargateTask[Fargate Container Task: application.py]
        end
    end
    ECR[(Amazon ECR Repo)] -->|Pulls Image| FargateTask
    CloudWatch[CloudWatch Logs /ecs/fargate-tictactoe] <---|Logs| FargateTask
```

---

## 📁 Application Components

* `application.py`: Standalone Python Flask app featuring an interactive 2-player Tic-Tac-Toe game, scoreboard, system metrics, and `/health` route.
* `Dockerfile`: Container build file exposing port 80 and serving `application.py` via `gunicorn`.
* `requirements.txt`: Python package requirements (`flask`, `gunicorn`).

---

## 🚀 Container Build & Deployment Guide

### Step 1: Build & Push Tic-Tac-Toe Container Image to Amazon ECR
```bash
# 1. Authenticate Docker with Amazon ECR
aws ecr get-login-password --region us-east-1 --profile Govind | docker login --username AWS --password-stdin <YOUR_ECR_REPO_URL>

# 2. Build Docker Image
docker build -t fargate-tictactoe .

# 3. Tag Docker Image
docker tag fargate-tictactoe:latest <YOUR_ECR_REPO_URL>:latest

# 4. Push Image to Amazon ECR
docker push <YOUR_ECR_REPO_URL>:latest
```

### Step 2: Deploy & Update AWS ECS Fargate Service
```bash
# Trigger fresh task rollout on ECS Fargate
aws ecs update-service \
    --cluster fargate-tictactoe-cluster \
    --service fargate-tictactoe-service \
    --force-new-deployment \
    --region us-east-1 \
    --profile Govind
```

---

## 🧪 Verification & Testing

* **Web UI**: Open `http://<ALB_DNS_NAME>` in your browser to play the 2-Player Tic-Tac-Toe game!
* **Health Check Endpoint**: `curl http://<ALB_DNS_NAME>/health`
* **JSON API Mode**: `curl -H "Accept: application/json" http://<ALB_DNS_NAME>/`
