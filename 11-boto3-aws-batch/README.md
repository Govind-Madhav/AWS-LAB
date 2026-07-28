# Experiment 11: Submitting AWS Batch Jobs using boto3

This directory contains a Python script that uses `boto3` to submit jobs programmatically to AWS Batch.

## Learning Objectives (CO5)
- Automate security, networking, and scaling tasks using AWS Batch with boto3 scripts.

## Prerequisites
- Python 3.8+ installed.
- Install packages:
  ```bash
  pip install -r requirements.txt
  ```
- AWS Batch Queue and Job Definition pre-configured in AWS.

## How to Run
Run the Python script with:
```bash
python batch_submitter.py
```
Check the source code of `batch_submitter.py` to change job queue and definition names.
