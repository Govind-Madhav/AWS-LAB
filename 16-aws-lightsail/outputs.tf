output "static_ip_address" {
  description = "Static Public IP Address of the Lightsail instance"
  value       = aws_lightsail_static_ip.static_ip.ip_address
}

output "web_app_url" {
  description = "Public URL for the 2-Player Tic-Tac-Toe Web App"
  value       = "http://${aws_lightsail_static_ip.static_ip.ip_address}"
}

output "instance_name" {
  description = "Name of the Lightsail instance"
  value       = aws_lightsail_instance.app_instance.name
}

output "ssh_private_key_pem" {
  description = "PEM encoded private key for SSH access"
  value       = tls_private_key.lightsail_key.private_key_pem
  sensitive   = true
}

output "ssh_command" {
  description = "SSH Command to connect to the Lightsail instance"
  value       = "ssh -i lightsail_key.pem ubuntu@${aws_lightsail_static_ip.static_ip.ip_address}"
}
