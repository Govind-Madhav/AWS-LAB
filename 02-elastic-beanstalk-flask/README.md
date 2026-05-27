# Experiment 2: Deploying a Flask App on AWS Elastic Beanstalk

This folder contains a sample Python (Flask) web application and the Terraform configuration to provision an AWS Elastic Beanstalk application and environment.

## Learning Objectives (CO1)

- Deploy a sample application on AWS Elastic Beanstalk using Python (Flask).

## File Structure

- `application.py`: The entry point for the Flask web application. Note that Elastic Beanstalk requires the application file to be named `application.py` and the Flask instance to be called `application`.
- `requirements.txt`: Python package dependencies (e.g., Flask).
- `main.tf`: Terraform code to provision Elastic Beanstalk Application and Environment.

## How to Deploy

1. Package the application:

   ```bash
   zip app.zip application.py requirements.txt
   ```
2. Initialize and deploy via Terraform:

   ```bash
   terraform init
   ```
   ```bash
   terraform apply
   ```
