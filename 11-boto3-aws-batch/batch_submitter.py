import boto3
import sys

# Configure profile and region
SESSION_PROFILE = "default"
REGION = "us-east-1"

def get_batch_client():
    try:
        session = boto3.Session(profile_name=SESSION_PROFILE, region_name=REGION)
        return session.client('batch')
    except Exception as e:
        print(f"Error creating boto3 session: {e}")
        sys.exit(1)

def submit_batch_job(job_name, job_queue, job_definition, command=None):
    client = get_batch_client()
    print(f"Submitting job '{job_name}' to queue '{job_queue}' using definition '{job_definition}'...")
    
    container_overrides = {}
    if command:
        container_overrides['command'] = command

    try:
        response = client.submit_job(
            jobName=job_name,
            jobQueue=job_queue,
            jobDefinition=job_definition,
            containerOverrides=container_overrides
        )
        print("Job submitted successfully!")
        print(f"Job ID: {response['jobId']}")
        print(f"Job Name: {response['jobName']}")
        return response
    except Exception as e:
        print(f"Failed to submit AWS Batch job: {e}")

if __name__ == "__main__":
    # Placeholders for testing - replace with your configured queue/definition names
    JOB_NAME = "lab-boto3-test-job"
    JOB_QUEUE = "lab-job-queue"
    JOB_DEFINITION = "lab-job-definition"
    COMMAND_OVERRIDE = ["echo", "Hello from AWS Batch job via Boto3!"]

    print("AWS Batch Job Submitter Script")
    # Uncomment below to run if you have configured AWS Batch resources
    # submit_batch_job(JOB_NAME, JOB_QUEUE, JOB_DEFINITION, COMMAND_OVERRIDE)
