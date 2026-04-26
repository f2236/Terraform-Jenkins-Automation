terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# Security Group for Jenkins Controller
resource "aws_security_group" "jenkins_controller" {
  name_prefix = "jenkins-controller-"
  description = "Security group for Jenkins controller"
  vpc_id      = var.vpc_id

  # Allow HTTP (8080) from user's IP only
  ingress {
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = [var.your_ip_cidr]
    description = "Jenkins UI from user IP"
  }

  # Allow SSH (22) from user's IP only
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.your_ip_cidr]
    description = "SSH from user IP"
  }

  # Allow Jenkins agents to connect (50000)
  ingress {
    from_port       = 50000
    to_port         = 50000
    protocol        = "tcp"
    security_groups = [aws_security_group.jenkins_agent.id]
    description     = "Jenkins agents"
  }

  # Allow all outbound traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound traffic"
  }

  tags = {
    Name = "jenkins-controller-sg"
  }
}

# Security Group for Jenkins Agent
resource "aws_security_group" "jenkins_agent" {
  name_prefix = "jenkins-agent-"
  description = "Security group for Jenkins build agent"
  vpc_id      = var.vpc_id

  # Allow SSH from Jenkins controller only
  ingress {
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.jenkins_controller.id]
    description     = "SSH from Jenkins controller"
  }

  # Allow all outbound traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound traffic"
  }

  tags = {
    Name = "jenkins-agent-sg"
  }

  depends_on = [aws_security_group.jenkins_controller]
}

# IAM Role for Jenkins Controller (access to AWS resources, ECR, Terraform backend)
resource "aws_iam_role" "jenkins_controller_role" {
  name_prefix = "jenkins-controller-role-"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "jenkins-controller-role"
  }
}

# IAM Policy for Jenkins Controller
resource "aws_iam_role_policy" "jenkins_controller_policy" {
  name_prefix = "jenkins-controller-policy-"
  role        = aws_iam_role.jenkins_controller_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "S3BackendAccess"
        Effect = "Allow"
        Action = [
          "s3:ListBucket",
          "s3:GetBucketVersioning",
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]
        Resource = [
          "arn:aws:s3:::*-terraform-state",
          "arn:aws:s3:::*-terraform-state/*"
        ]
      },
      {
        Sid    = "DynamoDBLocking"
        Effect = "Allow"
        Action = [
          "dynamodb:PutItem",
          "dynamodb:GetItem",
          "dynamodb:DeleteItem",
          "dynamodb:DescribeTable"
        ]
        Resource = "arn:aws:dynamodb:*:*:table/terraform-locks"
      },
      {
        Sid    = "ECRAccess"
        Effect = "Allow"
        Action = [
          "ecr:GetAuthorizationToken",
          "ecr:BatchGetImage",
          "ecr:GetDownloadUrlForLayer"
        ]
        Resource = "*"
      },
      {
        Sid    = "CloudWatchLogs"
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:*:*:*"
      }
    ]
  })
}

# IAM Role for Jenkins Agent (similar permissions)
resource "aws_iam_role" "jenkins_agent_role" {
  name_prefix = "jenkins-agent-role-"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "jenkins-agent-role"
  }
}

# IAM Policy for Jenkins Agent
resource "aws_iam_role_policy" "jenkins_agent_policy" {
  name_prefix = "jenkins-agent-policy-"
  role        = aws_iam_role.jenkins_agent_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ECRPushPull"
        Effect = "Allow"
        Action = [
          "ecr:GetAuthorizationToken",
          "ecr:BatchGetImage",
          "ecr:PutImage",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "ecr:GetDownloadUrlForLayer",
          "ecr:DescribeRepositories",
          "ecr:ListImages"
        ]
        Resource = "*"
      },
      {
        Sid    = "S3BackendAccess"
        Effect = "Allow"
        Action = [
          "s3:ListBucket",
          "s3:GetBucketVersioning",
          "s3:GetObject",
          "s3:PutObject"
        ]
        Resource = [
          "arn:aws:s3:::*-terraform-state",
          "arn:aws:s3:::*-terraform-state/*"
        ]
      },
      {
        Sid    = "DynamoDBLocking"
        Effect = "Allow"
        Action = [
          "dynamodb:PutItem",
          "dynamodb:GetItem",
          "dynamodb:DeleteItem",
          "dynamodb:DescribeTable"
        ]
        Resource = "arn:aws:dynamodb:*:*:table/terraform-locks"
      },
      {
        Sid    = "CloudWatchLogs"
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:*:*:*"
      },
      {
        Sid    = "TerraformManagement"
        Effect = "Allow"
        Action = [
          "ec2:*",
          "autoscaling:*",
          "elasticloadbalancing:*",
          "rds:*",
          "s3:*",
          "iam:*"
        ]
        Resource = "*"
      }
    ]
  })
}

# IAM Instance Profile for Jenkins Controller
resource "aws_iam_instance_profile" "jenkins_controller_profile" {
  name_prefix = "jenkins-controller-profile-"
  role        = aws_iam_role.jenkins_controller_role.name
}

# IAM Instance Profile for Jenkins Agent
resource "aws_iam_instance_profile" "jenkins_agent_profile" {
  name_prefix = "jenkins-agent-profile-"
  role        = aws_iam_role.jenkins_agent_role.name
}

# Get latest Amazon Linux 2 AMI
data "aws_ami" "amazon_linux_2" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

# Jenkins Controller EC2 Instance
resource "aws_instance" "jenkins_controller" {
  ami                    = data.aws_ami.amazon_linux_2.id
  instance_type          = var.controller_instance_type
  key_name               = var.key_pair_name
  subnet_id              = var.public_subnet_id
  iam_instance_profile   = aws_iam_instance_profile.jenkins_controller_profile.name
  vpc_security_group_ids = [aws_security_group.jenkins_controller.id]

  # EBS Configuration
  root_block_device {
    volume_type           = "gp3"
    volume_size           = 30
    delete_on_termination = true
    encrypted             = true

    tags = {
      Name = "jenkins-controller-root"
    }
  }

  # Jenkins installation script
  user_data = base64encode(file("${path.module}/user-data-controller.sh"))

  monitoring = true

  tags = {
    Name = "jenkins-controller"
  }

  depends_on = [aws_security_group.jenkins_controller]
}

# Jenkins Agent EC2 Instance
resource "aws_instance" "jenkins_agent" {
  ami                    = data.aws_ami.amazon_linux_2.id
  instance_type          = var.agent_instance_type
  key_name               = var.key_pair_name
  subnet_id              = var.private_subnet_id
  iam_instance_profile   = aws_iam_instance_profile.jenkins_agent_profile.name
  vpc_security_group_ids = [aws_security_group.jenkins_agent.id]

  # EBS Configuration
  root_block_device {
    volume_type           = "gp3"
    volume_size           = 50
    delete_on_termination = true
    encrypted             = true

    tags = {
      Name = "jenkins-agent-root"
    }
  }

  # Build agent setup script
  user_data = base64encode(file("${path.module}/user-data-agent.sh"))

  monitoring = true

  tags = {
    Name = "jenkins-agent"
  }

  depends_on = [aws_security_group.jenkins_agent]
}

# Elastic IP for Jenkins Controller (for consistent access)
resource "aws_eip" "jenkins_controller" {
  instance = aws_instance.jenkins_controller.id
  domain   = "vpc"

  tags = {
    Name = "jenkins-controller-eip"
  }

  depends_on = [aws_instance.jenkins_controller]
}
