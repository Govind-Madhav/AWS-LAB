# AWS Lab - Terraform Repository

This repository is configured to manage real AWS resources using Terraform.

---

## 1. Prerequisites
Ensure you have authenticated using the AWS CLI. If you logged in using IAM Identity Center / SSO (creating profiles like `Govind` or `Govind-Madhav` in your config), you are ready to go.

---

## 2. Configuration Options
In [main.tf](file:///E:/My%20projects/AWS-LAB/main.tf), you can configure which AWS CLI profile to use:
*   By default, it uses the `Govind` profile.
*   To switch profiles or regions, you can either edit the default values in `main.tf` or pass variables on the CLI.

---

## 3. Terraform Commands to Try

### Step A: Initialize the Workspace
Downloads the AWS and Random providers needed for this configuration:
```bash
terraform init
```

### Step B: Generate an Execution Plan
See what resources Terraform will create on your real AWS account:
```bash
terraform plan
```
*(If you need to switch to the `Govind-Madhav` profile, run: `terraform plan -var="aws_profile=Govind-Madhav"`)*

### Step C: Apply Changes
Deploys the unique S3 bucket to your real AWS account:
```bash
terraform apply
```

### Step D: Destroy Resources
Clean up the resources to avoid any charges:
```bash
terraform destroy
```
