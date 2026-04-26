#!/bin/bash
# Jenkins Agent Installation Script
# Logs to /var/log/user-data.log

set -e

LOG_FILE="/var/log/user-data.log"

{
  echo "========================================"
  echo "Starting Jenkins Agent Setup"
  echo "Time: $(date)"
  echo "========================================"

  # Update system packages
  echo "[$(date)] Updating system packages..."
  yum update -y
  yum install -y amazon-cloudwatch-agent

  # Install Java 17
  echo "[$(date)] Installing Java 17..."
  amazon-linux-extras install -y java-17-amazon-corretto
  java -version

  # Install Git
  echo "[$(date)] Installing Git..."
  yum install -y git

  # Install Docker
  echo "[$(date)] Installing Docker..."
  amazon-linux-extras install -y docker
  systemctl start docker
  systemctl enable docker
  usermod -a -G docker ec2-user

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

  # Install additional build tools
  echo "[$(date)] Installing build tools..."
  yum install -y gcc g++ make autoconf automake libtool python3-devel python3-pip \
    git-lfs jq wget curl vim openssh-server openssh-clients ntp

  # Install Node.js (for sample app - optional but recommended)
  echo "[$(date)] Installing Node.js..."
  amazon-linux-extras install -y nodejs18

  # Install Python tools (for SonarQube and tests)
  echo "[$(date)] Installing Python tools..."
  pip3 install --upgrade pip
  pip3 install pytest pytest-cov coverage pyyaml requests

  # Enable and start SSH server
  echo "[$(date)] Configuring SSH..."
  systemctl enable sshd
  systemctl start sshd

  # Create Jenkins agent user and directory
  echo "[$(date)] Creating Jenkins agent user and directories..."
  useradd -m -s /bin/bash jenkins-agent || true
  mkdir -p /home/jenkins-agent/jenkins-agent
  chown -R jenkins-agent:jenkins-agent /home/jenkins-agent/jenkins-agent
  chmod 700 /home/jenkins-agent/jenkins-agent

  # Generate SSH key pair for Jenkins agent
  echo "[$(date)] Generating SSH key for Jenkins agent..."
  mkdir -p /home/jenkins-agent/.ssh
  ssh-keygen -t rsa -N "" -f /home/jenkins-agent/.ssh/id_rsa -C "jenkins-agent" || true
  cat /home/jenkins-agent/.ssh/id_rsa.pub >> /home/jenkins-agent/.ssh/authorized_keys
  chmod 600 /home/jenkins-agent/.ssh/authorized_keys
  chmod 700 /home/jenkins-agent/.ssh
  chown -R jenkins-agent:jenkins-agent /home/jenkins-agent/.ssh

  # Allow ec2-user to connect as jenkins-agent
  mkdir -p /home/ec2-user/.ssh
  ssh-keygen -t rsa -N "" -f /home/ec2-user/.ssh/jenkins-agent-key -C "jenkins-agent" || true
  cat /home/ec2-user/.ssh/jenkins-agent-key.pub >> /home/jenkins-agent/.ssh/authorized_keys
  chmod 600 /home/jenkins-agent/.ssh/authorized_keys
  chown -R jenkins-agent:jenkins-agent /home/jenkins-agent/.ssh

  # Configure sudo for jenkins-agent to run docker without password
  echo "[$(date)] Configuring sudoers..."
  echo "jenkins-agent ALL=(ALL) NOPASSWD:/usr/bin/docker" >> /etc/sudoers.d/jenkins-agent || true
  chmod 440 /etc/sudoers.d/jenkins-agent

  # Install Trivy for vulnerability scanning
  echo "[$(date)] Installing Trivy..."
  TRIVY_VERSION="0.48.0"
  wget https://github.com/aquasecurity/trivy/releases/download/v${TRIVY_VERSION}/trivy_${TRIVY_VERSION}_Linux-64bit.tar.gz
  tar zxvf trivy_${TRIVY_VERSION}_Linux-64bit.tar.gz
  mv trivy /usr/local/bin/
  chmod +x /usr/local/bin/trivy
  rm trivy_${TRIVY_VERSION}_Linux-64bit.tar.gz

  # Install tfsec for Terraform security scanning
  echo "[$(date)] Installing tfsec..."
  curl -s https://raw.githubusercontent.com/aquasecurity/tfsec/master/scripts/install_linux.sh | bash || true

  # Install SonarQube Scanner
  echo "[$(date)] Installing SonarQube Scanner..."
  SONAR_SCANNER_VERSION="5.0.1.3006"
  wget https://binaries.sonarsource.com/Distribution/sonar-scanner-cli/sonar-scanner-cli-${SONAR_SCANNER_VERSION}-linux.zip
  unzip sonar-scanner-cli-${SONAR_SCANNER_VERSION}-linux.zip
  mv sonar-scanner-${SONAR_SCANNER_VERSION}-linux /opt/sonar-scanner
  chmod +x /opt/sonar-scanner/bin/sonar-scanner
  ln -s /opt/sonar-scanner/bin/sonar-scanner /usr/local/bin/sonar-scanner || true
  rm sonar-scanner-cli-${SONAR_SCANNER_VERSION}-linux.zip

  # Configure ec2-user for command execution
  echo "[$(date)] Configuring ec2-user..."
  usermod -a -G docker ec2-user
  usermod -a -G jenkins-agent ec2-user || true

  # Sync time with NTP
  echo "[$(date)] Syncing time..."
  systemctl enable ntpd
  systemctl start ntpd

  echo "========================================"
  echo "Jenkins Agent Setup Complete"
  echo "Time: $(date)"
  echo "========================================"
  echo "Agent details:"
  echo "- Agent user: jenkins-agent"
  echo "- Agent directory: /home/jenkins-agent/jenkins-agent"
  echo "- Tools installed: Docker, Git, AWS CLI, Terraform, Trivy, tfsec, SonarQube Scanner"
  echo "========================================"

} 2>&1 | tee -a $LOG_FILE

# Ensure permissions are correct
chmod 644 $LOG_FILE
