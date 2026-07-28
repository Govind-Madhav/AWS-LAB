# Experiment 1: EC2 Auto Scaling with Application Load Balancer (ALB)

This directory contains Terraform code to set up high-availability EC2 instances in an Auto Scaling Group (ASG) behind an Application Load Balancer (ALB).

## Learning Objectives (CO1)
- Set up and manage EC2 Auto Scaling with an Application Load Balancer for high availability.

## Architecture Components
- **VPC & Subnets:** High availability requires deploying EC2 instances across multiple Availability Zones.
- **Security Groups:** 
  - ALB Security Group: Allows HTTP (port 80) from anywhere.
  - EC2 Instance Security Group: Allows traffic only from the ALB Security Group.
- **Application Load Balancer (ALB):** Routes traffic to the Auto Scaling Group instances.
- **Launch Template:** Defines configuration for EC2 instances (AMI, Instance Type, User Data script to start a basic web server).
- **Auto Scaling Group (ASG):** Scales instances automatically based on CPU/traffic or maintains a fixed number of instances.

## How to Deploy
1. Ensure your AWS credentials are configured.
2. Initialize Terraform:
   ```bash
   terraform init
   ```
3. Plan deployment:
   ```bash
   terraform plan
   ```
4. Apply the configuration:
   ```bash
   terraform apply
   ```
