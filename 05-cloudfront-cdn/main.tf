provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile
}

# S3 Origin Bucket
resource "aws_s3_bucket" "origin" {
  bucket        = "${var.bucket_name}-${random_id.suffix.hex}"
  force_destroy = true
}

resource "random_id" "suffix" {
  byte_length = 4
}

# CloudFront Origin Access Control (OAC)
resource "aws_cloudfront_origin_access_control" "default" {
  name                              = "s3-oac"
  description                       = "S3 OAC for CloudFront"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# CloudFront Distribution
resource "aws_cloudfront_distribution" "s3_distribution" {
  # (Add origin, enabled, default_cache_behavior, restrictions, and viewer_certificate here)
}
