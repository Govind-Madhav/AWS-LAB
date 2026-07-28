import boto3
import sys

# Configure profile and region
SESSION_PROFILE = "default"
REGION = "us-east-1"

# ANSI Terminal Colors
RED = "\033[91m"
GREEN = "\033[92m"
YELLOW = "\033[93m"
CYAN = "\033[96m"
RESET = "\033[0m"

def get_session():
    try:
        return boto3.Session(profile_name=SESSION_PROFILE, region_name=REGION)
    except Exception as e:
        print(f"{RED}Error creating boto3 session: {e}{RESET}")
        print(f"{YELLOW}Please configure your default AWS credentials.{RESET}")
        sys.exit(1)

def check_ec2(session):
    print(f"{CYAN}Checking EC2 Instances...{RESET}")
    client = session.client('ec2')
    try:
        response = client.describe_instances(
            Filters=[
                {'Name': 'instance-state-name', 'Values': ['pending', 'running', 'shutting-down', 'stopping', 'stopped']},
                {'Name': 'tag:Environment', 'Values': ['Lab']}
            ]
        )
        found = []
        for reservation in response.get('Reservations', []):
            for inst in reservation.get('Instances', []):
                name = next((t['Value'] for t in inst.get('Tags', []) if t['Key'] == 'Name'), 'Unnamed')
                found.append(f"Instance: {inst['InstanceId']} ({name}) - State: {inst['State']['Name']}")
        return found
    except Exception as e:
        return [f"EC2 Check failed: {e}"]

def check_elbv2(session):
    print(f"{CYAN}Checking Load Balancers & Target Groups...{RESET}")
    client = session.client('elbv2')
    found = []
    try:
        lbs = client.describe_load_balancers()
        for lb in lbs.get('LoadBalancers', []):
            if 'lab' in lb['LoadBalancerName'].lower():
                found.append(f"ALB: {lb['LoadBalancerName']} - DNS: {lb['DNSName']}")
    except Exception as e:
        found.append(f"ALB check failed: {e}")

    try:
        tgs = client.describe_target_groups()
        for tg in tgs.get('TargetGroups', []):
            if 'lab' in tg['TargetGroupName'].lower():
                found.append(f"Target Group: {tg['TargetGroupName']}")
    except Exception as e:
        found.append(f"Target Group check failed: {e}")
        
    return found

def check_autoscaling(session):
    print(f"{CYAN}Checking Auto Scaling Groups...{RESET}")
    client = session.client('autoscaling')
    try:
        response = client.describe_auto_scaling_groups()
        found = []
        for asg in response.get('AutoScalingGroups', []):
            if 'lab' in asg['AutoScalingGroupName'].lower():
                found.append(f"ASG: {asg['AutoScalingGroupName']} - Desired: {asg['DesiredCapacity']}")
        return found
    except Exception as e:
        return [f"ASG check failed: {e}"]

def check_ecs(session):
    print(f"{CYAN}Checking ECS Clusters...{RESET}")
    client = session.client('ecs')
    try:
        response = client.list_clusters()
        found = []
        for arn in response.get('clusterArns', []):
            name = arn.split('/')[-1]
            if 'lab' in name.lower():
                found.append(f"ECS Cluster: {name}")
        return found
    except Exception as e:
        return [f"ECS check failed: {e}"]

def check_eks(session):
    print(f"{CYAN}Checking EKS Clusters...{RESET}")
    client = session.client('eks')
    try:
        response = client.list_clusters()
        found = []
        for name in response.get('clusters', []):
            if 'lab' in name.lower():
                found.append(f"EKS Cluster: {name}")
        return found
    except Exception as e:
        return [f"EKS check failed: {e}"]

def check_lambda(session):
    print(f"{CYAN}Checking Lambda Functions...{RESET}")
    client = session.client('lambda')
    try:
        response = client.list_functions()
        found = []
        for fn in response.get('Functions', []):
            if 'lab' in fn['FunctionName'].lower():
                found.append(f"Lambda: {fn['FunctionName']}")
        return found
    except Exception as e:
        return [f"Lambda check failed: {e}"]

def check_vpc(session):
    print(f"{CYAN}Checking Custom VPC...{RESET}")
    client = session.client('ec2')
    try:
        response = client.describe_vpcs(
            Filters=[{'Name': 'tag:Name', 'Values': ['lab-vpc']}]
        )
        found = []
        for vpc in response.get('Vpcs', []):
            found.append(f"VPC: {vpc['VpcId']} - CIDR: {vpc['CidrBlock']}")
        return found
    except Exception as e:
        return [f"VPC check failed: {e}"]

def main():
    print(f"{YELLOW}===================================================={RESET}")
    print(f"{YELLOW}         AWS LAB RUNNING RESOURCES CHECKER          {RESET}")
    print(f"{YELLOW}===================================================={RESET}")
    
    session = get_session()
    
    all_active_resources = []
    
    # Run service checkers
    all_active_resources.extend(check_ec2(session))
    all_active_resources.extend(check_elbv2(session))
    all_active_resources.extend(check_autoscaling(session))
    all_active_resources.extend(check_ecs(session))
    all_active_resources.extend(check_eks(session))
    all_active_resources.extend(check_lambda(session))
    all_active_resources.extend(check_vpc(session))
    
    # Filter failures out of the active list
    failures = [r for r in all_active_resources if "failed:" in r]
    active = [r for r in all_active_resources if "failed:" not in r]
    
    print(f"\n{YELLOW}====================== RESULTS ======================{RESET}")
    if active:
        print(f"{RED}WARNING: The following active Lab resources were found in your AWS account:{RESET}")
        for res in active:
            print(f" - {res}")
        print(f"\n{RED}Please run 'terraform destroy' in the corresponding directories to avoid AWS charges.{RESET}")
    else:
        print(f"{GREEN}SUCCESS: No running lab resources found! (All destroyed successfully.){RESET}")
        
    if failures:
        print(f"\n{YELLOW}Note: Some service checks skipped/failed due to missing configurations or permissions:{RESET}")
        for fail in failures:
            print(f" - {fail}")
            
    print(f"{YELLOW}===================================================={RESET}")

if __name__ == "__main__":
    main()
