variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "aws_profile" {
  type    = string
  default = "default"
}

variable "container_image" {
  description = "Docker image to run in ECS"
  type        = string
  default     = "nginx:alpine"
}
