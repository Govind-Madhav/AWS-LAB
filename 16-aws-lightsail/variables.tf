variable "aws_region" {
  description = "AWS region for deployment"
  type        = string
  default     = "us-east-1"
}

variable "aws_profile" {
  description = "AWS CLI profile to use"
  type        = string
  default     = "default"
}

variable "app_name" {
  description = "Name prefix for resources"
  type        = string
  default     = "lightsail-tictactoe"
}

variable "blueprint_id" {
  description = "Operating system blueprint ID for Lightsail instance"
  type        = string
  default     = "ubuntu_22_04"
}

variable "bundle_id" {
  description = "Instance size/bundle ID for Lightsail instance (nano_3_0 = $3.50/mo, 512MB RAM, 1 vCPU)"
  type        = string
  default     = "nano_3_0"
}
