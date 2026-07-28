# Shared Custom VPC for AWS Labs

This directory contains the Terraform configuration to provision a shared Custom VPC with public and private subnets across multiple Availability Zones. 

Other labs will dynamically discover this VPC and its subnets using tags.

## Architecture
- **VPC CIDR:** `10.0.0.0/16`
- **Subnets:**
  - 2 Public Subnets (CIDRs: `10.0.1.0/24`, `10.0.2.0/24`) in distinct Availability Zones (e.g. `us-east-1a`, `us-east-1b`).
  - 2 Private Subnets (CIDRs: `10.0.10.0/24`, `10.0.11.0/24`) in distinct Availability Zones.
- **Routing:**
  - Internet Gateway (IGW) routing outbound traffic from Public Subnets to the internet.
  - Public Route Table associated with Public Subnets.
  - Private Route Table associated with Private Subnets.

## How to Deploy
1. Initialize Terraform:
   ```bash
   terraform init
   ```
2. Deploy the VPC:
   ```bash
   terraform apply
   ```
