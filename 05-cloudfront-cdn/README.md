# Experiment 5: AWS CloudFront for Content Distribution

This folder contains Terraform configuration to provision an AWS CloudFront Distribution integrated with an S3 Origin or Application Load Balancer.

## Learning Objectives (CO2)
- Configure AWS CloudFront for efficient content distribution and optimize global access to web applications.

## Architecture Components
- **Origin (S3 Bucket):** Holds static assets (images, web pages, videos).
- **CloudFront Origin Access Control (OAC):** Restricts S3 bucket access so objects can only be read through CloudFront, preventing direct S3 access.
- **CloudFront Distribution:** Cache nodes at edge locations globally to reduce latency.

## How to Deploy
Initialize and apply with Terraform:
```bash
terraform init
terraform apply
```
