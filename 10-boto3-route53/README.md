# Experiment 10: Route 53 DNS Management using boto3

This directory contains a Python script utilizing the `boto3` library to automate the creation, update, and deletion of DNS records in AWS Route 53.

## Learning Objectives (CO5)
- Automate security, networking, and scaling tasks using AWS Route 53 with boto3 scripts.

## Prerequisites
- Python 3.8+ installed.
- Install packages:
  ```bash
  pip install -r requirements.txt
  ```
- AWS CLI credentials configured (usually via `aws configure` or by setting profiles in `~/.aws/credentials`).

## How to Run
Run the Python script with:
```bash
python dns_manager.py
```
Check the source code of `dns_manager.py` to change the domain name and record target.
