import boto3
import sys

# Configure your profile and region
SESSION_PROFILE = "default"
REGION = "us-east-1"

def get_route53_client():
    try:
        session = boto3.Session(profile_name=SESSION_PROFILE, region_name=REGION)
        return session.client('route53')
    except Exception as e:
        print(f"Error creating boto3 session: {e}")
        sys.exit(1)

def create_dns_record(hosted_zone_id, domain_name, ip_address, record_type='A', ttl=300):
    client = get_route53_client()
    print(f"Creating/Updating {record_type} record for {domain_name} -> {ip_address}...")
    
    try:
        response = client.change_resource_record_sets(
            HostedZoneId=hosted_zone_id,
            ChangeBatch={
                'Comment': 'Automated via boto3 script',
                'Changes': [
                    {
                        'Action': 'UPSERT',
                        'ResourceRecordSet': {
                            'Name': domain_name,
                            'Type': record_type,
                            'TTL': ttl,
                            'ResourceRecords': [{'Value': ip_address}]
                        }
                    }
                ]
            }
        )
        print("Response received from Route 53:")
        print(response)
        return response
    except Exception as e:
        print(f"Failed to create DNS record: {e}")

if __name__ == "__main__":
    # Placeholders for testing - replace with your Hosted Zone ID and Domain
    HOSTED_ZONE_ID = "ZXXXXXXXXXXXXXXXXXXXX" 
    DOMAIN_NAME = "lab.example.com"
    TARGET_IP = "192.0.2.1"
    
    print("Route 53 DNS Automation Script")
    # Uncomment below to run if you have configured Hosted Zone
    # create_dns_record(HOSTED_ZONE_ID, DOMAIN_NAME, TARGET_IP)
