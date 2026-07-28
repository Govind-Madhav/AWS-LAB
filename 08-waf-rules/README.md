# Experiment 8: Configuring AWS WAF Rules for Enhanced Security

This folder contains Terraform configuration to provision an AWS WAFv2 Web ACL (Web Application Firewall) with basic rules such as IP blocking, rate limiting, and standard managed rules.

## Learning Objectives (CO3 & CO5)
- Enhance security, scalability, and performance using AWS WAF.
- Write scripts/configurations to enforce security policies.

## Key Resources
- **WAFv2 Web ACL:** The resource containing all the rule configurations.
- **IP Set:** List of blocked/allowed IP addresses.
- **Rule Groups:** Custom or AWS Managed Rules (like Common Rule Set or SQL Injection protection).

## How to Deploy
Run using Terraform:
```bash
terraform init
terraform apply
```
