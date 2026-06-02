output "vpc_id" {
  description = "The ID of the VPC"
  value       = aws_vpc.main.id
}

output "glb_arn" {
  description = "The ARN of the Gateway Load Balancer"
  value       = aws_lb.glb.arn
}

output "glb_id" {
  description = "The ID of the Gateway Load Balancer"
  value       = aws_lb.glb.id
}

output "glb_endpoint_service_name" {
  description = "The service name of the GWLB endpoint service"
  value       = aws_vpc_endpoint_service.glb_service.service_name
}
