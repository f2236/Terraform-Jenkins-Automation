output "sonarqube_public_ip" {
  description = "Public IP address of SonarQube server"
  value       = aws_eip.sonarqube.public_ip
}

output "sonarqube_url" {
  description = "SonarQube web UI URL"
  value       = "http://${aws_eip.sonarqube.public_ip}:9000"
}

output "sonarqube_security_group_id" {
  description = "Security Group ID for SonarQube"
  value       = aws_security_group.sonarqube.id
}

output "ecr_repository_url" {
  description = "ECR repository URL"
  value       = aws_ecr_repository.app.repository_url
}

output "ecr_repository_arn" {
  description = "ECR repository ARN"
  value       = aws_ecr_repository.app.arn
}

output "ecr_registry_id" {
  description = "ECR registry ID (AWS Account ID)"
  value       = aws_ecr_repository.app.registry_id
}
