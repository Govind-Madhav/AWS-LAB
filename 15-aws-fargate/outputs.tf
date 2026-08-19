output "alb_dns_name" {
  description = "Public URL of the Application Load Balancer"
  value       = "http://${aws_lb.fargate_alb.dns_name}"
}

output "s3_bucket_name" {
  description = "Name of the dedicated Amazon S3 Storage Bucket for Fargate"
  value       = aws_s3_bucket.app_storage.id
}

output "ecr_repository_url" {
  description = "URL of the ECR Repository"
  value       = aws_ecr_repository.app_repo.repository_url
}

output "ecs_cluster_name" {
  description = "Name of the ECS Cluster"
  value       = aws_ecs_cluster.main.name
}

output "ecs_service_name" {
  description = "Name of the ECS Service"
  value       = aws_ecs_service.fargate_service.name
}

output "docker_push_commands" {
  description = "Commands to build, tag, and push the Tic-Tac-Toe container image to AWS ECR"
  value       = <<EOF
1. Authenticate Docker to AWS ECR:
   aws ecr get-login-password --region ${var.aws_region} --profile ${var.aws_profile} | docker login --username AWS --password-stdin ${aws_ecr_repository.app_repo.repository_url}

2. Build Docker Image:
   docker build -t ${var.app_name} .

3. Tag Image:
   docker tag ${var.app_name}:latest ${aws_ecr_repository.app_repo.repository_url}:latest

4. Push Image to ECR:
   docker push ${aws_ecr_repository.app_repo.repository_url}:latest

5. Force ECS Deployment Update:
   aws ecs update-service --cluster ${aws_ecs_cluster.main.name} --service ${aws_ecs_service.fargate_service.name} --force-new-deployment --region ${var.aws_region} --profile ${var.aws_profile}
EOF
}
