# Terraform variables for SonarQube and ECR
# Replace placeholder values with your own

aws_region              = "us-east-1"
vpc_id                  = "vpc-xxxxxxxx"
public_subnet_id        = "subnet-xxxxxxxx"
key_pair_name           = "your-keypair"
your_ip_cidr            = "203.0.113.45/32"
sonarqube_instance_type = "t3.small"
app_name                = "devops-sample-app"

# Get these values from Jenkins controller/agent Terraform output
jenkins_agent_security_group_id = "sg-xxxxxxxx"
jenkins_agent_iam_role_arn      = "arn:aws:iam::123456789012:role/jenkins-agent-role"
