# Experiment 7: CloudFormation Template to Provision EC2

This folder contains an AWS CloudFormation template to deploy an EC2 instance into the default VPC.

## Learning Objectives (CO3 & CO4)
- Understand and write basic CloudFormation templates.
- Provision single virtual machines using Infrastructure-as-Code.

## How to Deploy
You can deploy this template using the AWS CLI or the AWS Management Console.

### Via AWS CLI
```bash
aws cloudformation create-stack \
  --stack-name ec2-provision-stack \
  --template-body file://template.yaml \
  --parameters ParameterKey=InstanceType,ParameterValue=t2.micro \
  --profile default
```

### Via AWS Console
1. Navigate to the CloudFormation console.
2. Click **Create Stack** > **With new resources (standard)**.
3. Choose **Upload a template file** and select `template.yaml`.
4. Fill in the parameters and launch.
