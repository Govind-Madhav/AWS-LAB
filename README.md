# AWS Cloud Infrastructure Lab Repository

This repository contains practical hands-on AWS lab environments covering containerization, load balancing, serverless architectures, DNS management, and web application deployment.

---

## 1. Prerequisites
Ensure you have authenticated using the AWS CLI. If you logged in using IAM Identity Center / SSO (creating profiles like `Govind` or `Govind-Madhav` in your config), you are ready to go.

---

## 2. AWS Profile & Configuration
Configure which AWS CLI profile to use by specifying your AWS profile name (`Govind` or `Govind-Madhav`) or setting environment variables:
* AWS Region: `us-east-1` (default)
* AWS Profile: `Govind`

---

## 📂 Repository Labs Index

| Lab Folder | Description | Key Services |
| :--- | :--- | :--- |
| [`00-custom-vpc`](file:///e:/My%20projects/AWS-LAB/00-custom-vpc) | Custom AWS VPC with public/private subnets, IGW, and NAT | VPC, Subnets, IGW, Route Tables |
| [`01-ec2-asg-alb`](file:///e:/My%20projects/AWS-LAB/01-ec2-asg-alb) | High Availability EC2 Auto Scaling Group behind ALB | EC2, ASG, ALB, Security Groups |
| [`02-elastic-beanstalk-flask`](file:///e:/My%20projects/AWS-LAB/02-elastic-beanstalk-flask) | Flask Web App on AWS Elastic Beanstalk | Elastic Beanstalk, S3, IAM |
| [`03-ecs-fargate`](file:///e:/My%20projects/AWS-LAB/03-ecs-fargate) | ECS Fargate Cluster & Task Definition | ECS, Fargate, IAM |
| [`04-ecs-service`](file:///e:/My%20projects/AWS-LAB/04-ecs-service) | Blue/Green ECS Service Target Groups | ECS, Target Groups, ALB |
| [`05-cloudfront-cdn`](file:///e:/My%20projects/AWS-LAB/05-cloudfront-cdn) | CloudFront CDN distribution with S3 Origin | CloudFront, S3 |
| [`06-lambda-apigateway`](file:///e:/My%20projects/AWS-LAB/06-lambda-apigateway) | Serverless REST API with Lambda & API Gateway | Lambda, API Gateway, IAM |
| [`07-cloudformation-ec2`](file:///e:/My%20projects/AWS-LAB/07-cloudformation-ec2) | CloudFormation stack provisioning EC2 instance | CloudFormation, EC2 |
| [`08-waf-rules`](file:///e:/My%20projects/AWS-LAB/08-waf-rules) | AWS WAF Web ACL rules protection | WAFv2, Security |
| [`09-terraform-eks`](file:///e:/My%20projects/AWS-LAB/09-terraform-eks) | Kubernetes Cluster on AWS EKS | EKS, Worker Nodes, IAM |
| [`10-boto3-route53`](file:///e:/My%20projects/AWS-LAB/10-boto3-route53) | Route 53 DNS Record Management | Boto3, Route 53 |
| [`11-boto3-aws-batch`](file:///e:/My%20projects/AWS-LAB/11-boto3-aws-batch) | Batch Job Queue & Compute Environments | Boto3, AWS Batch |
| [`12-cloudformation-asg-alb`](file:///e:/My%20projects/AWS-LAB/12-cloudformation-asg-alb) | CloudFormation ASG & ALB Infrastructure | CloudFormation, ASG, ALB |
| [`13-nlb`](file:///e:/My%20projects/AWS-LAB/13-nlb) | Network Load Balancer (Layer 4 TCP) | NLB, Target Groups |
| [`14-glb`](file:///e:/My%20projects/AWS-LAB/14-glb) | Gateway Load Balancer for virtual appliances | GLB, Route Tables |
| [`15-aws-fargate`](file:///e:/My%20projects/AWS-LAB/15-aws-fargate) | **AWS ECS Fargate 2-Player Tic-Tac-Toe Web App** | ECS, Fargate, ALB, ECR, CloudWatch |
| [`16-aws-lightsail`](file:///e:/My%20projects/AWS-LAB/16-aws-lightsail) | **AWS Lightsail 2-Player Tic-Tac-Toe Web App** | Lightsail Instance, Static IP, Docker |
