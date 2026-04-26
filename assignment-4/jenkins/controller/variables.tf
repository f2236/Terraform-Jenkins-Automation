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
  description = "Public subnet ID for Jenkins controller"
  type        = string
}

variable "private_subnet_id" {
  description = "Private subnet ID for Jenkins agent"
  type        = string
}

variable "controller_instance_type" {
  description = "EC2 instance type for Jenkins controller (minimum t3.medium)"
  type        = string
  default     = "t3.medium"

  validation {
    condition     = can(regex("^t3\\.(medium|large|xlarge)|^t3a\\.(medium|large|xlarge)|^t4g\\.(medium|large|xlarge)", var.controller_instance_type))
    error_message = "Controller instance type should be t3.medium or larger for Jenkins stability."
  }
}

variable "agent_instance_type" {
  description = "EC2 instance type for Jenkins build agent"
  type        = string
  default     = "t3.medium"
}

variable "key_pair_name" {
  description = "EC2 Key Pair name for SSH access"
  type        = string
}

variable "your_ip_cidr" {
  description = "Your public IP in CIDR format (e.g., 203.0.113.45/32)"
  type        = string

  validation {
    condition     = can(regex("^\\d{1,3}\\.\\d{1,3}\\.\\d{1,3}\\.\\d{1,3}/32$", var.your_ip_cidr))
    error_message = "Must be a valid IP in CIDR format with /32 suffix (e.g., 203.0.113.45/32)."
  }
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "dev"
}

variable "project_name" {
  description = "Project name for resource tagging"
  type        = string
  default     = "devops-a4"
}
