# Terraform variables for Jenkins Controller and Agent
# IMPORTANT: Replace the placeholder values with your own before running terraform apply

# AWS Region
aws_region = "us-east-1"  # Change to your preferred AWS region

# VPC and Subnet IDs from Assignment 3
vpc_id              = "vpc-xxxxxxxx"  # Replace with your VPC ID from Assignment 3
public_subnet_id    = "subnet-xxxxxxxx"  # Replace with public subnet ID for Jenkins controller
private_subnet_id   = "subnet-xxxxxxxx"  # Replace with private subnet ID for Jenkins agent

# EC2 Configuration
controller_instance_type = "t3.medium"  # Minimum t3.medium (2GB RAM required)
agent_instance_type      = "t3.medium"  # Recommended for build tasks

# SSH Key Pair
key_pair_name = "your-keypair"  # Replace with your EC2 key pair name

# Your Public IP (for SSH and Jenkins UI access)
# To find your IP: curl https://checkip.amazonaws.com/
your_ip_cidr = "203.0.113.45/32"  # Replace with your public IP in CIDR format (e.g., 1.2.3.4/32)

# Project Configuration
environment  = "dev"
project_name = "devops-a4"
