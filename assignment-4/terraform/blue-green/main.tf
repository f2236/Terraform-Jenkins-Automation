# Blue-Green Deployment Infrastructure
# Task 7: Dual ASG and target groups for zero-downtime deployments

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

# Application Load Balancer (from Assignment 3, reference here)
resource "aws_lb" "app" {
  name               = "devops-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [var.alb_security_group_id]
  subnets            = var.subnet_ids

  enable_deletion_protection = false

  tags = {
    Name = "devops-alb"
  }
}

# Target Group - Blue
resource "aws_lb_target_group" "blue" {
  name        = "devops-app-blue"
  port        = 3000
  protocol    = "HTTP"
  vpc_id      = var.vpc_id
  target_type = "instance"

  health_check {
    healthy_threshold   = 2
    unhealthy_threshold = 2
    timeout             = 3
    interval            = 30
    path                = "/health"
    matcher             = "200"
  }

  tags = {
    Name = "devops-app-blue"
  }
}

# Target Group - Green
resource "aws_lb_target_group" "green" {
  name        = "devops-app-green"
  port        = 3000
  protocol    = "HTTP"
  vpc_id      = var.vpc_id
  target_type = "instance"

  health_check {
    healthy_threshold   = 2
    unhealthy_threshold = 2
    timeout             = 3
    interval            = 30
    path                = "/health"
    matcher             = "200"
  }

  tags = {
    Name = "devops-app-green"
  }
}

# ALB Listener - Main (production traffic)
resource "aws_lb_listener" "main" {
  load_balancer_arn = aws_lb.app.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.blue.arn
  }

  tags = {
    Name = "main-listener"
  }
}

# ALB Listener - Test (for smoke testing)
resource "aws_lb_listener" "test" {
  load_balancer_arn = aws_lb.app.arn
  port              = 8080
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.green.arn
  }

  tags = {
    Name = "test-listener"
  }
}

# Launch Template
resource "aws_launch_template" "app" {
  name_prefix   = "devops-app-"
  image_id      = var.ami_id
  instance_type = var.instance_type

  iam_instance_profile {
    name = var.instance_profile_name
  }

  security_groups = [var.instance_security_group_id]

  user_data = base64encode(templatefile("${path.module}/user-data.sh", {
    ecr_repository = var.ecr_repository
    image_tag      = var.image_tag
  }))

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "devops-app-instance"
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Auto Scaling Group - Blue
resource "aws_autoscaling_group" "blue" {
  name                = "devops-app-asg-blue"
  vpc_zone_identifier = var.subnet_ids
  target_group_arns   = [aws_lb_target_group.blue.arn]
  health_check_type   = "ELB"
  health_check_grace_period = 300

  min_size         = var.asg_min_size
  max_size         = var.asg_max_size
  desired_capacity = var.asg_desired_capacity

  launch_template {
    id      = aws_launch_template.app.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "devops-app-blue"
    propagate_at_launch = true
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Auto Scaling Group - Green
resource "aws_autoscaling_group" "green" {
  name                = "devops-app-asg-green"
  vpc_zone_identifier = var.subnet_ids
  target_group_arns   = [aws_lb_target_group.green.arn]
  health_check_type   = "ELB"
  health_check_grace_period = 300

  min_size         = var.asg_min_size
  max_size         = var.asg_max_size
  desired_capacity = 0  # Start with 0 instances, will be scaled up during deployment

  launch_template {
    id      = aws_launch_template.app.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "devops-app-green"
    propagate_at_launch = true
  }

  lifecycle {
    create_before_destroy = true
  }
}
