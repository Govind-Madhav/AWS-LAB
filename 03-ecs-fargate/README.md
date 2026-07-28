# Experiment 3: Deploying Containers on AWS ECS Fargate

This folder contains a template Dockerfile and Terraform code to deploy containerized applications using AWS ECS with the serverless Fargate launch type.

## Learning Objectives (CO1)
- Develop the application to implement Fargate.

## Architecture Components
- **ECS Cluster:** The logical grouping of tasks/services.
- **ECS Task Definition:** Specifies the Docker container image, memory, CPU, port mappings, and environments.
- **ECS Service (Fargate):** Runs and maintains the specified number of task definitions.
- **Networking:** VPC, subnets, and security groups allowing internet access to the container.

## How to Deploy
1. Build and push your Docker image to Amazon ECR (Elastic Container Registry) or use a public image like `nginx:alpine`.
2. Configure Terraform variable values.
3. Deploy the architecture:
   ```bash
   terraform init
   ```
   ```bash
   terraform apply
   ```
