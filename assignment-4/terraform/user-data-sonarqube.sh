#!/bin/bash
# SonarQube Server Installation Script
# Deploys SonarQube using Docker with H2 embedded database

set -e

LOG_FILE="/var/log/user-data.log"

{
  echo "========================================"
  echo "Starting SonarQube Setup"
  echo "Time: $(date)"
  echo "========================================"

  # Update system packages
  echo "[$(date)] Updating system packages..."
  yum update -y
  yum install -y amazon-cloudwatch-agent

  # Install Docker
  echo "[$(date)] Installing Docker..."
  amazon-linux-extras install -y docker
  systemctl start docker
  systemctl enable docker

  # Increase virtual memory for SonarQube
  echo "[$(date)] Configuring system settings for SonarQube..."
  sysctl -w vm.max_map_count=262144
  sysctl -w fs.file-max=65536
  echo "vm.max_map_count=262144" >> /etc/sysctl.conf
  echo "fs.file-max=65536" >> /etc/sysctl.conf

  # Create directories for SonarQube persistence
  echo "[$(date)] Creating SonarQube data directories..."
  mkdir -p /opt/sonarqube/data
  mkdir -p /opt/sonarqube/extensions
  mkdir -p /opt/sonarqube/logs
  chmod -R 777 /opt/sonarqube

  # Pull and run SonarQube Docker image
  echo "[$(date)] Starting SonarQube Docker container..."
  docker run -d \
    --name sonarqube \
    -p 9000:9000 \
    -p 9092:9092 \
    -e SONAR_JDBC_URL=jdbc:h2:tcp://localhost:9092/sonarqube \
    -e SONAR_JDBC_DRIVER=org.h2.Driver \
    -e SONAR_JDBC_LOGIN=sa \
    -e SONAR_JDBC_PASSWORD= \
    -v /opt/sonarqube/data:/opt/sonarqube/data \
    -v /opt/sonarqube/extensions:/opt/sonarqube/extensions \
    -v /opt/sonarqube/logs:/opt/sonarqube/logs \
    --restart unless-stopped \
    sonarqube:10.2-community

  # Wait for SonarQube to start
  echo "[$(date)] Waiting for SonarQube to start (up to 10 minutes)..."
  for i in {1..120}; do
    if docker exec sonarqube curl -s http://localhost:9000/api/system/health | grep -q "UP"; then
      echo "[$(date)] SonarQube started successfully!"
      break
    fi
    echo "[$(date)] Attempt $i/120: Waiting for SonarQube..."
    sleep 5
  done

  # Log SonarQube status
  echo "[$(date)] SonarQube container status:"
  docker ps | grep sonarqube

  echo "========================================"
  echo "SonarQube Setup Complete"
  echo "Time: $(date)"
  echo "========================================"
  echo "SonarQube Details:"
  echo "- URL: http://<instance-ip>:9000"
  echo "- Default username: admin"
  echo "- Default password: admin"
  echo "- Please change password after first login"
  echo "========================================"

} 2>&1 | tee -a $LOG_FILE

chmod 644 $LOG_FILE
