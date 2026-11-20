# Experiment 7: CloudFormation Template to Provision EC2 Instance with Web Server

This directory contains an AWS CloudFormation template (`template.yaml`) designed to automatically provision an Amazon EC2 instance with an Apache Web Server, Security Group, dynamic AMI resolution via SSM Parameter Store, and automated metadata display.

---

## 🎯 Learning Objectives
- **Infrastructure as Code (IaC)**: Write, validate, and deploy declarative AWS CloudFormation templates.
- **Dynamic Parameterization**: Query System Manager (SSM) Parameter Store to fetch the latest Amazon Linux 2023 AMI automatically.
- **Security & Networking**: Provision custom EC2 Security Groups with ingress rules for HTTP (Port 80) and SSH (Port 22).
- **Automated Bootstrapping**: Use EC2 `UserData` scripts to install Apache (`httpd`) and retrieve IMDSv2 metadata dynamically.

---

## 🏗️ Architecture Overview

- **AWS CloudFormation Stack**: `ec2-provision-stack`
- **EC2 Instance**: Amazon Linux 2023 (`t2.micro` or `t3.micro`)
- **Security Group**: Allows inbound TCP port 80 (HTTP) and port 22 (SSH)
- **Web Application**: Serves an HTML page detailing Instance ID & Availability Zone using IMDSv2

---

## 🛠️ Step-by-Step Deployment Instructions

### 1. Validate CloudFormation Template
Before deploying, validate the template syntax using the AWS CLI:
```bash
aws cloudformation validate-template \
  --template-body file://template.yaml \
  --region us-east-1 \
  --profile Govind
```

---

### 2. Deploy Stack via AWS CLI
Deploy the stack using `aws cloudformation create-stack` or `deploy`:

```bash
aws cloudformation create-stack \
  --stack-name ec2-provision-stack \
  --template-body file://template.yaml \
  --parameters ParameterKey=InstanceType,ParameterValue=t2.micro \
  --region us-east-1 \
  --profile Govind
```

To wait for stack creation to finish:
```bash
aws cloudformation wait stack-create-complete \
  --stack-name ec2-provision-stack \
  --region us-east-1 \
  --profile Govind
```

---

### 3. Deploy Stack via AWS Console
1. Open the **AWS CloudFormation Console**.
2. Click **Create Stack** > **With new resources (standard)**.
3. Select **Upload a template file** and choose [`template.yaml`](file:///e:/My%20projects/AWS-LAB/07-cloudformation-ec2/template.yaml).
4. Specify **Stack Name** (e.g., `ec2-provision-stack`).
5. Configure parameters (`InstanceType`, optional `KeyName`, `SSHLocation`).
6. Click **Next** through Options and submit **Create Stack**.

---

### 4. Verify Stack Outputs & Test Web Server
Retrieve the stack outputs to get the Public IP and Web URL:

```bash
aws cloudformation describe-stacks \
  --stack-name ec2-provision-stack \
  --query "Stacks[0].Outputs" \
  --region us-east-1 \
  --profile Govind
```

Sample Output:
```json
[
  { "OutputKey": "InstanceId", "OutputValue": "i-0abc12345def67890" },
  { "OutputKey": "PublicIp", "OutputValue": "54.210.12.34" },
  { "OutputKey": "WebUrl", "OutputValue": "http://54.210.12.34" }
]
```

Test the web server in your browser or terminal:
```bash
curl http://<PUBLIC_IP>
```

---

## 🧹 Stack Cleanup
When finished with the lab, delete the CloudFormation stack to tear down all provisioned resources:

```bash
aws cloudformation delete-stack \
  --stack-name ec2-provision-stack \
  --region us-east-1 \
  --profile Govind
```
