provider "aws" {
  region  = "us-east-1"
  profile = "default"
}

# 1. Create an IP Set for blocked IPs
resource "aws_wafv2_ip_set" "blocked_ips" {
  name               = "lab-blocked-ips"
  description        = "IPs blocked by default"
  scope              = "REGIONAL" # Or CLOUDFRONT for global resources
  ip_address_version = "IPV4"
  addresses          = ["192.0.2.0/24", "198.51.100.0/22"]
}

# 2. Create Web ACL
resource "aws_wafv2_web_acl" "main" {
  name        = "lab-web-acl"
  description = "Web ACL to protect regional resources"
  scope       = "REGIONAL"

  default_action {
    allow {}
  }

  rule {
    name     = "BlockIPSetRule"
    priority = 1

    action {
      block {}
    }

    statement {
      ip_set_reference_statement {
        arn = aws_wafv2_ip_set.blocked_ips.arn
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "BlockIPSetRuleMetric"
      sampled_requests_enabled   = true
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "LabWebACLMetric"
    sampled_requests_enabled   = true
  }
}
