output "stack_id" {
  description = "The ID of the deployed CloudFormation Stack"
  value       = aws_cloudformation_stack.ec2_stack.id
}

output "instance_id" {
  description = "The EC2 Instance ID provisioned by the stack"
  value       = aws_cloudformation_stack.ec2_stack.outputs["InstanceId"]
}

output "public_ip" {
  description = "The public IP of the EC2 instance"
  value       = aws_cloudformation_stack.ec2_stack.outputs["PublicIp"]
}

output "web_url" {
  description = "The HTTP Web URL"
  value       = "http://${aws_cloudformation_stack.ec2_stack.outputs["PublicIp"]}"
}
