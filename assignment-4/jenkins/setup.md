# Jenkins Setup and Configuration Guide

This guide provides step-by-step instructions for setting up Jenkins controller and build agent infrastructure using Terraform, configuring the initial setup wizard, and preparing Jenkins for CI/CD pipeline execution.

## Architecture Overview

```
┌─────────────────────────────────────────────────────────┐
│                    Internet                              │
│              (Your IP for SSH/HTTP access)              │
└────────────────────────┬────────────────────────────────┘
                         │
         ┌───────────────┴────────────────┐
         │                                 │
    ┌────▼─────────────────┐    ┌────────▼────────────┐
    │   Jenkins Controller  │    │  Build Agent       │
    │  (Public Subnet)      │    │ (Private Subnet)   │
    │  - Port 8080: HTTP    │    │ - Port 22: SSH     │
    │  - Port 50000: Agent  │    │ - Docker + tools   │
    └──────────────────────┘    └────────────────────┘
```

## Prerequisites

- AWS Account with VPC from Assignment 3
- Terraform >= 1.0
- AWS CLI v2 configured
- SSH key pair for EC2 instances
- Local IP address for security group rules
- Jenkins recommended: 2GB minimum RAM

## Step 1: Provision Infrastructure via Terraform

### 1.1 Update Terraform Variables

Edit `terraform/controller/terraform.tfvars`:

```hcl
# Modify with your values
aws_region              = "us-east-1"
controller_instance_type = "t3.medium"  # Minimum recommended
agent_instance_type     = "t3.medium"
key_pair_name           = "your-key-pair"
your_ip_cidr           = "YOUR_PUBLIC_IP/32"  # e.g., 203.0.113.45/32
vpc_id                 = "vpc-xxxxx"
private_subnet_id      = "subnet-xxxxx"
public_subnet_id       = "subnet-xxxxx"
```

### 1.2 Deploy Controller

```bash
cd terraform/controller
terraform init
terraform plan
terraform apply

# Note the outputs:
# - jenkins_controller_public_ip
# - jenkins_controller_security_group_id
```

### 1.3 Deploy Build Agent

```bash
cd terraform/agent
terraform init
terraform plan
terraform apply

# Note the outputs:
# - jenkins_agent_private_ip
# - jenkins_agent_security_group_id
```

Wait 5-10 minutes for Jenkins to start on controller (user_data script runs in background).

## Step 2: Initial Jenkins Setup Wizard

### 2.1 Access Jenkins

1. Get the controller public IP from Terraform output:
   ```bash
   cd terraform/controller
   terraform output jenkins_controller_public_ip
   ```

2. In your browser, navigate to: `http://<PUBLIC_IP>:8080`

3. You'll see the "Unlock Jenkins" page

### 2.2 Retrieve Initial Password

SSH into the Jenkins controller:
```bash
ssh -i /path/to/key.pem ec2-user@<PUBLIC_IP>

# On the instance:
sudo cat /var/lib/jenkins/secrets/initialAdminPassword
```

Copy the password and paste it into Jenkins UI.

### 2.3 Install Plugins

Jenkins will suggest the "Install suggested plugins" button. Click it.

**Additional Required Plugins:** After suggested plugins finish, go to **Manage Jenkins > Manage Plugins > Available** and install:

| Plugin Name | Plugin ID |
|---|---|
| Pipeline | workflow-aggregator |
| Git | git |
| GitHub Branch Source | github-branch-source |
| Docker Pipeline | docker-workflow |
| Credentials Binding | credentials-binding |
| Pipeline Utility Steps | pipeline-utility-steps |
| SonarQube Scanner | sonarqube-generic-coverage |
| Blue Ocean | blueocean |
| EC2 | ec2 |
| Slack Notification | slack |
| Email Extension | email-ext |
| Timestamper | timestamper |
| Log Parser | log-parser |
| Groovy | groovy |

**Installation steps:**
1. Go to **Manage Jenkins > Manage Plugins**
2. Search for each plugin
3. Check the checkbox and scroll to bottom
4. Click **Install without restart**
5. Check **Restart Jenkins when installation is complete**

### 2.4 Create Admin User

During setup wizard:
- Username: (your choice, not "admin")
- Full name: (your name)
- Email: (your email)
- Password: (strong password - save this!)
- Confirm password

### 2.5 Save Configuration

Click **Save and Finish** to complete setup wizard.

## Step 3: Configure Build Agent

### 3.1 Add Agent Node in Jenkins

1. Go to **Manage Jenkins > Manage Nodes and Clouds**
2. Click **New Node**
3. Fill in details:

| Field | Value |
|---|---|
| Node name | `linux-agent` |
| Type | Permanent Agent |
| Remote root directory | `/home/ec2-user/jenkins-agent` |
| Labels | `linux-agent` |
| Usage | Only build jobs with label expressions matching this node |
| Launch method | Launch agents via SSH |
| Host | `<AGENT_PRIVATE_IP>` (from Terraform output) |
| Credentials | Create SSH credentials (see Step 4) |
| Host Key Verification Strategy | Non verifying Verification Strategy |
| Availability | Keep this agent online as much as possible |

4. Click **Save**

### 3.2 Verify Agent Connection

- Go to **Manage Jenkins > Manage Nodes and Clouds**
- Click on `linux-agent` node
- Check status in the UI - should show "Agent is online"
- Check log: **Monitor console** should show "Agent connected"

### 3.3 Test Agent

1. Create a simple test job:
   - **New Item > Pipeline**
   - Name: `test-agent-connection`
   - Pipeline script (inline):
     ```groovy
     pipeline {
         agent {
             label 'linux-agent'
         }
         stages {
             stage('Test') {
                 steps {
                     sh '''
                        echo "Hello from Linux Agent!"
                        whoami
                        pwd
                        docker --version
                        java -version
                        terraform --version
                     '''
                 }
             }
         }
     }
     ```
   - Click **Build Now**
   - Verify output shows commands run on agent

## Step 4: Create Global Credentials

⚠️ **IMPORTANT:** Never commit credentials to Git. All secrets must be managed through Jenkins Credentials.

### 4.1 AWS Access Keys

1. Go to **Manage Jenkins > Manage Credentials**
2. Click **System > Global credentials** (unrestricted)
3. Click **Add Credentials**

| Field | Value |
|---|---|
| Kind | AWS Credentials |
| Scope | Global (Jenkins, nodes, items, all child items, etc) |
| Access Key ID | `AKIA...` (from AWS IAM) |
| Secret Access Key | (paste your secret) |
| ID | `aws-credentials` |
| Description | AWS access key for Jenkins |

4. Click **Create**

### 4.2 GitHub Personal Access Token

1. Go to GitHub > Settings > Developer settings > Personal access tokens
2. Generate new token with scopes:
   - `repo` (full control of private repositories)
   - `admin:repo_hook` (write access to hooks)
   - `admin:org_hook` (write access to org hooks)

3. In Jenkins, add credential:

| Field | Value |
|---|---|
| Kind | Secret text |
| Scope | Global |
| Secret | (paste GitHub PAT) |
| ID | `github-pat` |
| Description | GitHub Personal Access Token |

### 4.3 SSH Key for Agent (if not using IAM instance role)

| Field | Value |
|---|---|
| Kind | SSH Username with private key |
| Scope | Global |
| Username | `ec2-user` |
| Private Key | (paste contents of ~/.ssh/id_rsa) |
| Passphrase | (if key has passphrase) |
| ID | `ssh-agent-key` |
| Description | SSH key for build agent |

### 4.4 SonarQube Token

(To be added after Task 4 - SonarQube deployment)

| Field | Value |
|---|---|
| Kind | Secret text |
| Scope | Global |
| Secret | (SonarQube project token) |
| ID | `sonarqube-token` |
| Description | SonarQube server token |

### 4.5 Slack Webhook

1. Create Slack app and webhook (see [Slack documentation](https://api.slack.com/apps))
2. Add to Jenkins:

| Field | Value |
|---|---|
| Kind | Secret text |
| Scope | Global |
| Secret | (Slack webhook URL) |
| ID | `slack-webhook` |
| Description | Slack webhook for notifications |

### 4.6 Docker Registry Credentials (for ECR)

For ECR, use IAM role on agent instead of credentials. See Task 5 for details.

### 4.7 Verify Credentials

Go to **Manage Jenkins > Manage Credentials > System > Global credentials**

You should see:
- `aws-credentials` (AWS Credentials type)
- `github-pat` (Secret text type)
- `ssh-agent-key` (SSH Username with private key type)
- `sonarqube-token` (Secret text type)
- `slack-webhook` (Secret text type)

**IDs are visible, values are masked** ✓

## Step 5: Configure GitHub Integration

### 5.1 Add GitHub Server Configuration

1. Go to **Manage Jenkins > System Configuration**
2. Scroll to **GitHub** section
3. Click **Add GitHub Server**

| Field | Value |
|---|---|
| Name | `github.com` |
| GitHub URL | `https://github.com` |
| API URL | `https://api.github.com` |
| Credentials | Select `github-pat` from dropdown |

4. Click **Test connection** - should show "Credentials verified"
5. Scroll to bottom and click **Save**

### 5.2 Add GitHub Webhook

In your GitHub repository:

1. Go to **Settings > Webhooks**
2. Click **Add webhook**

| Field | Value |
|---|---|
| Payload URL | `http://<JENKINS_PUBLIC_IP>:8080/github-webhook/` |
| Content type | application/json |
| Events | Push events + Pull request events |
| Active | ✓ Checked |

3. Click **Add webhook**

Verify green checkmark appears (webhook delivery successful).

## Step 6: Save Plugin List

SSH into controller and save installed plugins list:

```bash
ssh -i /path/to/key.pem ec2-user@<PUBLIC_IP>

# Export plugins
curl -s http://localhost:8080/pluginManager/api/json?tree=plugins\[shortName,version\] \
  --user admin:<API_TOKEN> | jq '.plugins[] | "\(.shortName):\(.version)"' > plugins.txt

# Copy to local machine
# Then commit to git repository at jenkins/plugins.txt
```

## Step 7: Verify Setup

### Checklist

- [ ] Jenkins accessible at `http://<IP>:8080`
- [ ] Admin user created and can login
- [ ] All required plugins installed (check **Manage Plugins**)
- [ ] Build agent `linux-agent` shows as online
- [ ] All 5 global credentials visible (IDs only, values masked)
- [ ] GitHub webhook shows "Last delivery successful"
- [ ] Test pipeline runs on agent and succeeds

## Troubleshooting

### Jenkins Controller Won't Start

```bash
ssh -i /path/to/key.pem ec2-user@<PUBLIC_IP>

# Check user_data script logs
tail -f /var/log/user-data.log

# Check Jenkins service
systemctl status jenkins
journalctl -u jenkins -n 50
```

### Agent Won't Connect

```bash
# On agent, check SSH server
systemctl status sshd

# On controller, check agent logs
tail -f /var/log/jenkins/jenkins.log | grep -i agent

# Verify security groups
aws ec2 describe-security-groups --group-ids <AGENT_SG_ID>
```

### Plugin Installation Fails

1. Wait for Jenkins to fully restart
2. Try installing one plugin at a time
3. Check Jenkins logs for errors
4. Increase Java heap: `JENKINS_JAVA_OPTIONS="-Xmx2g" systemctl restart jenkins`

### Cannot Clone GitHub Repository

1. Verify PAT has `repo` and `admin:repo_hook` scopes
2. Test credentials in Jenkins: **Test Connection** in GitHub server config
3. Check if repository is truly private (webhook fails on public repos differently)
4. Verify SSH key added to GitHub (if using SSH instead of HTTPS)

## Next Steps

1. ✓ Infrastructure provisioned
2. ✓ Jenkins installed and configured
3. ✓ Build agent connected
4. → Proceed to Task 2: Create sample application and Jenkinsfile
5. → Proceed to Task 3: Build shared library
6. → Proceed to Task 4: Deploy SonarQube

## Resources

- [Jenkins Official Documentation](https://www.jenkins.io/doc/)
- [Jenkins Configuration as Code Plugin](https://plugins.jenkins.io/configuration-as-code/)
- [AWS EC2 User Data](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/user-data.html)
- [Groovy Language Documentation](https://groovy-lang.org/documentation.html)
