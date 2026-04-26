variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "vpc_id" {
  description = "VPC ID from Assignment 3"
  type        = string
}

variable "public_subnet_id" {
  description = "Public subnet ID for SonarQube server"
  type        = string
}

variable "sonarqube_instance_type" {
  description = "EC2 instance type for SonarQube (minimum t3.small)"
  type        = string
  default     = "t3.small"

  validation {
    condition     = can(regex("^t3\\.(small|medium|large|xlarge)", var.sonarqube_instance_type))
    error_message = "SonarQube requires minimum t3.small instance type."
  }
}

variable "key_pair_name" {
  description = "EC2 Key Pair name for SSH access"
  type        = string
}

variable "your_ip_cidr" {
  description = "Your public IP in CIDR format for SSH and SonarQube access"
  type        = string
}

variable "app_name" {
  description = "Application name for ECR repository"
  type        = string
  default     = "devops-sample-app"
}

variable "jenkins_agent_security_group_id" {
  description = "Security Group ID of Jenkins agent"
  type        = string
}

variable "jenkins_agent_iam_role_arn" {
  description = "IAM role ARN of Jenkins agent for ECR access"
  type        = string
}
