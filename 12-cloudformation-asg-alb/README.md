# Experiment 12: Auto Scaling Group with ALB (CloudFormation Template)

This folder contains an AWS CloudFormation template to deploy an Auto Scaling Group (ASG) behind an Application Load Balancer (ALB).

## Learning Objectives (CO5)
- Deploy and configure load-balanced, auto-scaled application infrastructure using AWS CloudFormation.

## How to Deploy
Deploy via AWS CLI or Console:

```bash
aws cloudformation create-stack \
  --stack-name asg-alb-stack \
  --template-body file://template.yaml \
  --capabilities CAPABILITY_IAM \
  --profile default
```
