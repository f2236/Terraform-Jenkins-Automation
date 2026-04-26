# Assignment 4: CI/CD Pipeline with Jenkins and Groovy

A comprehensive DevOps project implementing a full CI/CD pipeline using Jenkins on AWS infrastructure, featuring declarative pipelines, code quality scanning, Docker containerization, and Blue-Green deployment.

## Team Members

| Member | Roll Number | Contribution |
|--------|-------------|--------------|
| Team Member 1 | XXXX | Task X, Y, Z |
| Team Member 2 | XXXX | Task A, B, C |

## Prerequisites

- AWS Account with appropriate IAM permissions
- Private GitHub Repository (forked from Assignment 2/3)
- Linux machine or WSL to run Terraform
- terraform >= 1.0
- AWS CLI v2 configured with credentials
- Docker installed locally for building images

## Project Structure

```
assignment-4/
├── README.md                          # This file
├── app/                               # Sample application (Node.js/Python/Java)
│   ├── src/                           # Application source code
│   ├── tests/                         # Unit and integration tests
│   ├── package.json                   # Dependency manifest
│   └── Dockerfile                     # Multi-stage container build
├── jenkins/                           # Jenkins configuration & infrastructure
│   ├── controller/                    # Jenkins controller Terraform
│   ├── agent/                         # Build agent Terraform
│   ├── plugins.txt                    # List of installed plugins
│   └── setup.md                       # Step-by-step setup guide
├── pipelines/                         # Jenkinsfile implementations
│   ├── Jenkinsfile                    # Main application pipeline
│   └── infra-pipeline                 # Infrastructure CI/CD pipeline
├── terraform/                         # Infrastructure from Assignment 3 + Blue-Green
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   ├── backend.tf
│   └── blue-green/                    # Blue-Green specific resources
├── observability/                     # Monitoring and logging
│   ├── docker-compose.yml             # Prometheus & Grafana setup
│   ├── dashboards/                    # Grafana dashboard JSON
│   └── runbook.md                     # Operational runbook
└── .gitignore                         # Ignore sensitive files
```

## Getting Started

### 1. Infrastructure Setup (Assignment 3 Prerequisites)

Ensure you have completed Assignment 3 with:
- VPC with public and private subnets
- RDS database
- S3 bucket for Terraform state
- DynamoDB table for state locking
- Security Groups configured

### 2. Jenkins Installation (Task 1)

Follow [jenkins/setup.md](jenkins/setup.md) for detailed setup instructions including:
- Provisioning Jenkins controller EC2 instance
- Configuring build agent in private subnet
- Installing required plugins
- Setting up credentials

**Quick Start:**
```bash
cd terraform
terraform init
terraform plan
terraform apply
```

### 3. Deploy Sample Application

The sample application is located in `app/` with pre-configured tests.

### 4. Configure and Trigger Pipeline

- Add the `Jenkinsfile` as a Multibranch Pipeline job in Jenkins
- Configure GitHub webhook for automatic triggering
- Verify the pipeline runs on the `linux-agent` label

### 5. Deploy Supporting Services

Deploy SonarQube, Prometheus, and Grafana using provided infrastructure code.

## Task Breakdown

### Task 1: Jenkins Installation and Configuration
- [x] EC2 provisioning via Terraform
- [x] Jenkins LTS + dependencies installation
- [x] Initial setup wizard completion
- [x] Build agent configuration
- [x] Global credentials setup
- [x] GitHub integration

**Deliverables:** Screenshots of Jenkins dashboard, agents, credentials, plugins, and sample pipeline run

### Task 2: Declarative Pipeline with Parallel Stages
- [x] Sample application with tests
- [x] Main Jenkinsfile with stages: Checkout → Build → Test → Package → Deploy
- [x] Parallel test execution (unit + integration)
- [x] Slack/email notifications
- [x] Multibranch Pipeline configuration
- [x] GitHub webhook integration

**Deliverables:** Blue Ocean visualization, parallel test screenshot, JUnit reports, Slack notifications

### Task 3: Reusable Groovy Shared Library
- [x] Separate `jenkins-shared-library` repository
- [x] Groovy classes (NotificationService, DockerHelper)
- [x] Global variables (notifySlack, buildAndPushImage, runSonarScan)
- [x] Refactored Jenkinsfile using shared library

**Deliverables:** Shared library repo link, registration screenshot, before/after Jenkinsfile diff

### Task 4: Code Quality with SonarQube
- [x] SonarQube deployment on EC2
- [x] Static analysis stage in pipeline
- [x] Quality Gate enforcement
- [x] Code coverage measurement (≥70% on new code)

**Deliverables:** SonarQube dashboard, Quality Gate config, passing/failing gate screenshots

### Task 5: Docker Build, Scanning, and ECR Push
- [x] Multi-stage Dockerfile (builder + runtime)
- [x] Trivy vulnerability scanning
- [x] ECR repository with lifecycle policy
- [x] IAM role for authentication
- [x] Dual tagging (commit SHA + branch)

**Deliverables:** Dockerfile, ECR screenshots, Trivy reports, failing/passing scans

### Task 6: Terraform CI/CD Pipeline
- [x] Parameterized `infra-pipeline` job
- [x] Stages: Checkout → Fmt & Validate → Security Scan → Plan → Manual Approval → Apply/Destroy
- [x] tfsec integration
- [x] Manual approval with timeout
- [x] State locking demonstration

**Deliverables:** Pipeline parameter form, console logs, approval prompt, tfsec report, lock demonstration

### Task 7: Blue-Green Deployment
- [x] Dual ASG and target group infrastructure
- [x] ALB listener logic for traffic switching
- [x] Smoke testing before switch
- [x] Automatic and manual rollback
- [x] S3 deployment log

**Deliverables:** Architecture diagram, target group screenshots, deployment logs, rollback evidence

## Jenkins Shared Library

The shared library is maintained in a separate repository: **[jenkins-shared-library](https://github.com/your-org/jenkins-shared-library)**

Key components:
- **Groovy Classes:**
  - `NotificationService` - Slack and email notifications
  - `DockerHelper` - Docker image build and push operations
  
- **Global Variables (Steps):**
  - `notifySlack` - Send Slack notifications
  - `buildAndPushImage` - Build and push Docker images
  - `runSonarScan` - Execute SonarQube analysis

## Deployment Workflow

### Manual Deployment Steps

1. **Deploy Infrastructure:**
   ```bash
   cd terraform
   terraform plan -out=tfplan
   terraform apply tfplan
   ```

2. **Trigger Application Pipeline:**
   - Push code to `main` branch or open a PR
   - Jenkins automatically detects and triggers build
   - Monitor progress in Blue Ocean

3. **Manual Rollback (if needed):**
   - Use dedicated rollback job
   - Flips ALB listener back to previous color
   - Documented in S3 deployment log

### Monitoring and Logs

- **Jenkins:** http://jenkins-controller:8080
- **SonarQube:** http://sonarqube:9000
- **Grafana:** http://localhost:3000
- **Deployment Log:** `s3://your-bucket/deployment-log.jsonl`

## Important Notes

⚠️ **Security:** 
- Never commit AWS credentials, Jenkins secrets, or private keys
- Use IAM roles for EC2 instances instead of long-lived credentials
- All secrets are managed via Jenkins Credentials Store

⚠️ **Git Workflow:**
- Create one branch per task/feature
- Submit code via Pull Requests
- Merge to `main` only after review and CI passes

⚠️ **Terraform State:**
- State is stored in S3 with DynamoDB locking
- Never commit `.terraform/` directories or `.tfstate` files
- Always use `terraform state` commands instead of manual state modifications

## Troubleshooting

### Jenkins Agent Not Connecting
- Check security group allows SSH from controller
- Verify agent key pair in Jenkins configuration
- Review agent logs: `tail -f ~/.jenkins/agent.log`

### SonarQube Not Starting
- Ensure EC2 instance is `t3.small` or larger
- Check Docker logs: `docker logs sonarqube`
- Verify port 9000 is accessible from Jenkins agent

### Blue-Green Deployment Fails
- Check ALB listener configuration
- Verify both target groups have healthy instances
- Review CloudWatch logs for instance launch failures

### Trivy Scan Timeouts
- Increase Jenkins build timeout in job configuration
- Pre-pull base images to agents to speed up builds

## Rollback Procedures

### Quick Rollback
```bash
# Use Jenkins job: rollback-blue-green
# Automatically switches traffic to previous color
```

### Manual Rollback (Emergency)
```bash
# SSH into Jenkins controller
aws elbv2 modify-listener \
  --listener-arn <LISTENER_ARN> \
  --default-actions Type=forward,TargetGroupArn=<PREVIOUS_TG_ARN>
```

## Teardown

To destroy all infrastructure and avoid AWS charges:

```bash
# Destroy application infrastructure
cd terraform
terraform destroy

# Note: Ensure backups are made before destroying
```

## References

- [Jenkins Documentation](https://www.jenkins.io/doc/)
- [Groovy Language Documentation](https://groovy-lang.org/documentation.html)
- [AWS Terraform Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [SonarQube Integration Guide](https://docs.sonarqube.org/latest/devops-platform/jenkins-integration/)
- [Blue Ocean Documentation](https://www.jenkins.io/doc/book/blueocean/)

## FAQ

**Q: Can I use a different programming language for the sample app?**
A: Yes, use Node.js + Express, Python Flask, or Spring Boot. Adjust test frameworks accordingly.

**Q: What if SonarQube takes too long to start?**
A: It can take 5-10 minutes on t3.small. Check Docker logs and wait for "SonarQube is up" message.

**Q: How do I verify the Blue-Green deployment worked?**
A: Check ALB listener in AWS Console → see target group change → verify app is running on new version.

---

**Last Updated:** April 26, 2026

For questions or issues, refer to individual task documentation in each folder.
