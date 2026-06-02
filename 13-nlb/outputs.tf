output "vpc_id" {
  description = "The ID of the VPC"
  value       = aws_vpc.main.id
}

output "nlb_arn" {
  description = "The ARN of the Network Load Balancer"
  value       = aws_lb.nlb.arn
}

output "nlb_dns_name" {
  description = "The DNS name of the Network Load Balancer"
  value       = aws_lb.nlb.dns_name
}

output "nlb_test_curl_command" {
  description = "Curl command to verify NLB traffic distribution across backend servers"
  value       = "curl http://${aws_lb.nlb.dns_name}"
}

output "backend_server_1_public_ip" {
  description = "Public IP of Backend Server 1"
  value       = aws_instance.nlb_server_1.public_ip
}

output "backend_server_2_public_ip" {
  description = "Public IP of Backend Server 2"
  value       = aws_instance.nlb_server_2.public_ip
}

output "global_accelerator_ips" {
  description = "The static IP addresses of the Global Accelerator"
  value       = aws_globalaccelerator_accelerator.main.ip_sets[0].ip_addresses
}

output "global_accelerator_dns_name" {
  description = "The DNS name of the Global Accelerator"
  value       = aws_globalaccelerator_accelerator.main.dns_name
}

output "global_accelerator_test_curl_command" {
  description = "Curl command to verify Global Accelerator traffic distribution"
  value       = "curl http://${aws_globalaccelerator_accelerator.main.dns_name}"
}

output "nlb_dns_name_west" {
  description = "The DNS name of the Network Load Balancer in us-west-1"
  value       = aws_lb.nlb_west.dns_name
}
