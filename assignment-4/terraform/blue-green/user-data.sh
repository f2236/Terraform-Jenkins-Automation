#!/bin/bash
# User data script for Blue-Green deployment instances
# Pulls and runs Docker container from ECR

set -e

LOG_FILE="/var/log/app-setup.log"

{
  echo "=== App Instance Setup ===" 
  echo "Time: $(date)"

  # Update packages
  yum update -y
  yum install -y docker awscli

  # Start Docker
  systemctl start docker
  systemctl enable docker

  # Get ECR login token
  echo "Logging into ECR..."
  aws ecr get-login-password --region $(ec2-metadata --availability-zone | cut -d' ' -f2 | sed 's/.$//' ) | \
    docker login --username AWS --password-stdin ${ecr_repository}

  # Pull image
  echo "Pulling Docker image: ${ecr_repository}:${image_tag}"
  docker pull ${ecr_repository}:${image_tag}

  # Run container
  echo "Starting container..."
  docker run -d \
    --name devops-app \
    -p 3000:3000 \
    --restart always \
    ${ecr_repository}:${image_tag}

  # Verify container is running
  sleep 5
  if docker ps | grep devops-app; then
    echo "✓ Container running successfully"
  else
    echo "✗ Container failed to start"
    docker logs devops-app
    exit 1
  fi

  echo "App setup completed successfully"

} 2>&1 | tee -a $LOG_FILE

chmod 644 $LOG_FILE
