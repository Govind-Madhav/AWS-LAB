variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "aws_profile" {
  type    = string
  default = "default"
}

variable "bucket_name" {
  description = "Name of the S3 bucket to create for the origin"
  type        = string
  default     = "lab-cloudfront-origin-bucket"
}
