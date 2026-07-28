# Experiment 9: Provisioning AWS EKS Cluster with Terraform

This folder contains Terraform configuration to provision a production-grade Amazon EKS (Elastic Kubernetes Service) cluster including a custom VPC and Node Groups.

## Learning Objectives (CO4)
- Implement Infrastructure-as-Code (IaC) techniques using Terraform for EKS provisioning.

## Architecture Components
- **VPC (`vpc.tf`):** Dedicated VPC with public and private subnets, NAT Gateways, and required tags for Kubernetes load balancers.
- **EKS Cluster (`eks.tf` & `main.tf`):** The Kubernetes Control Plane, IAM execution roles, and cluster security groups.
- **Managed Node Groups:** EC2 worker nodes running in private subnets to run containerized workloads.

## How to Deploy
1. EKS clusters take about 10-15 minutes to provision.
2. Initialize and deploy:
   ```bash
   terraform init
   ```
   ```bash
   terraform apply
   ```
