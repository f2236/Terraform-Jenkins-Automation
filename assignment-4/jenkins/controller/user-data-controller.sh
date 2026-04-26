#!/bin/bash
# Jenkins Controller Installation Script
# Logs to /var/log/user-data.log

set -e

LOG_FILE="/var/log/user-data.log"

{
  echo "========================================"
  echo "Starting Jenkins Controller Setup"
  echo "Time: $(date)"
  echo "========================================"

  # Update system packages
  echo "[$(date)] Updating system packages..."
  yum update -y
  yum install -y amazon-cloudwatch-agent

  # Install Java 17 (required for Jenkins 2.375+)
  echo "[$(date)] Installing Java 17..."
  amazon-linux-extras install -y java-17-amazon-corretto
  java -version

  # Add Jenkins repository and install Jenkins LTS
  echo "[$(date)] Installing Jenkins..."
  wget -O /etc/yum.repos.d/jenkins.repo https://pkg.jenkins.io/redhat-stable/jenkins.repo
  rpm --import https://pkg.jenkins.io/redhat-stable/jenkins.io.key
  yum install -y jenkins

  # Install Git
  echo "[$(date)] Installing Git..."
  yum install -y git

  # Install Docker
  echo "[$(date)] Installing Docker..."
  amazon-linux-extras install -y docker
  systemctl start docker
  systemctl enable docker
  usermod -a -G docker ec2-user
  usermod -a -G docker jenkins

  # Install AWS CLI
  echo "[$(date)] Installing AWS CLI v2..."
  yum install -y unzip
  curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
  unzip awscliv2.zip
  ./aws/install
  rm -rf aws awscliv2.zip

  # Install Terraform
  echo "[$(date)] Installing Terraform..."
  TERRAFORM_VERSION="1.6.0"
  wget https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}/terraform_${TERRAFORM_VERSION}_linux_amd64.zip
  unzip terraform_${TERRAFORM_VERSION}_linux_amd64.zip
  mv terraform /usr/local/bin/
  chmod +x /usr/local/bin/terraform
  rm terraform_${TERRAFORM_VERSION}_linux_amd64.zip
  terraform --version

  # Install additional tools for Jenkins
  echo "[$(date)] Installing additional tools..."
  yum install -y gcc python3-devel python3-pip git-lfs jq wget curl vim

  # Configure Jenkins Java memory
  echo "[$(date)] Configuring Jenkins Java options..."
  mkdir -p /etc/systemd/system/jenkins.service.d
  cat > /etc/systemd/system/jenkins.service.d/override.conf <<EOF
[Service]
Environment="JENKINS_JAVA_OPTIONS=-Xmx2g -Xms2g"
EOF

  # Enable and start Jenkins
  echo "[$(date)] Starting Jenkins service..."
  systemctl daemon-reload
  systemctl enable jenkins
  systemctl start jenkins

  # Wait for Jenkins to start (can take 2-5 minutes)
  echo "[$(date)] Waiting for Jenkins to start (up to 10 minutes)..."
  for i in {1..120}; do
    if curl -s http://localhost:8080/api/json > /dev/null 2>&1; then
      echo "[$(date)] Jenkins started successfully!"
      break
    fi
    echo "[$(date)] Attempt $i/120: Jenkins not ready yet..."
    sleep 5
  done

  # Get initial admin password
  echo "[$(date)] Jenkins initial admin password:"
  sleep 5  # Give Jenkins a moment more to generate password
  if [ -f /var/lib/jenkins/secrets/initialAdminPassword ]; then
    cat /var/lib/jenkins/secrets/initialAdminPassword
  else
    echo "Password file not found yet, check again in a few moments"
  fi

  # Create Jenkins plugins list
  echo "[$(date)] Installing suggested plugins and additional required plugins..."
  
  # Wait a bit for Jenkins to fully stabilize
  sleep 30

  # Post setup wizard to accept defaults and install suggested plugins
  # Note: This assumes running headless; manual UI completion may be needed
  echo "[$(date)] Initial admin password saved at /var/lib/jenkins/secrets/initialAdminPassword"
  echo "[$(date)] Complete setup wizard through Jenkins UI at http://<ip>:8080"

  echo "========================================"
  echo "Jenkins Controller Setup Complete"
  echo "Time: $(date)"
  echo "========================================"
  echo "Next steps:"
  echo "1. Access Jenkins at http://<public_ip>:8080"
  echo "2. Use initial password from /var/lib/jenkins/secrets/initialAdminPassword"
  echo "3. Complete setup wizard in Jenkins UI"
  echo "========================================"

} 2>&1 | tee -a $LOG_FILE

# Ensure permissions are correct
chmod 644 $LOG_FILE
