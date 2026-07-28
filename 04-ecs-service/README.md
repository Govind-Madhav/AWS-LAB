# Experiment 4: Container Deployment using ECS Service and Blue-Green Deployments

This folder contains Terraform configuration to deploy applications using ECS services. It focuses on the deployment, service scaling, and configuration of Blue-Green deployment strategies.

## Learning Objectives (CO2)
- Deploy and manage containerized applications using AWS ECS and implement blue-green deployment strategies.

## Architecture Components
- **ECS Service:** Used to run multiple tasks, handle load balancer integration, and control deployments.
- **Application Load Balancer (ALB):** Integrates with ECS service for traffic routing.
- **Blue & Green Target Groups:** Route traffic dynamically to old (blue) and new (green) deployments.
- **AWS CodeDeploy:** Often used to automate ECS Blue-Green deployments via ECS provider or CodeDeploy API.

## How to Run
Initialize and view the plan:
```bash
terraform init
terraform plan
```
