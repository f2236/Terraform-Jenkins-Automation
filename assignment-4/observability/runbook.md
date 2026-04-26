# DevOps Assignment 4 - Operational Runbook

## Table of Contents

1. [Emergency Procedures](#emergency-procedures)
2. [Daily Operations](#daily-operations)
3. [Troubleshooting](#troubleshooting)
4. [Maintenance](#maintenance)

## Emergency Procedures

### Blue-Green Deployment Rollback

If a deployment fails or causes issues:

```bash
# 1. Check current listener configuration
aws elbv2 describe-listeners \
  --load-balancer-arn <ALB_ARN> \
  --query 'Listeners[?Port==`80`]'

# 2. Switch traffic back to previous color
aws elbv2 modify-listener \
  --listener-arn <LISTENER_ARN> \
  --default-actions Type=forward,TargetGroupArn=<PREVIOUS_TG_ARN>

# 3. Verify change
curl -I http://<ALB_DNS_NAME>/health

# 4. Investigate failed deployment
tail -f /var/log/app-setup.log
docker logs devops-app
```

### Jenkins Controller Down

If Jenkins is unresponsive:

```bash
# 1. SSH to controller
ssh -i key.pem ec2-user@<CONTROLLER_IP>

# 2. Check Jenkins status
systemctl status jenkins
journalctl -u jenkins -n 50

# 3. Restart Jenkins
systemctl restart jenkins

# 4. Monitor startup
tail -f /var/log/jenkins/jenkins.log

# 5. Check memory
free -h
ps aux | grep jenkins
```

### Build Agent Disconnected

```bash
# 1. Check agent SSH connectivity
ssh -i key.pem -v ec2-user@<AGENT_PRIVATE_IP>

# 2. On agent, verify SSH is running
systemctl status sshd

# 3. Check firewall rules
aws ec2 describe-security-groups --group-ids <AGENT_SG>

# 4. In Jenkins, reconnect agent
# Go to: Manage Jenkins > Manage Nodes > <agent> > Launch agent
```

### SonarQube Issues

```bash
# 1. Check if running
docker ps | grep sonarqube

# 2. View logs
docker logs sonarqube

# 3. Wait for startup (can take 10+ minutes)
curl http://<SONARQUBE_IP>:9000/api/system/health

# 4. Restart if needed
docker restart sonarqube
```

## Daily Operations

### Check System Health

```bash
#!/bin/bash

echo "=== Jenkins Health ==="
curl -s http://<JENKINS_IP>:8080/api/json | jq '.numExecutors'

echo "=== SonarQube Health ==="
curl -s http://<SONARQUBE_IP>:9000/api/system/health | jq '.health'

echo "=== ALB Target Health ==="
aws elbv2 describe-target-health \
  --target-group-arn <BLUE_TG_ARN> \
  --query 'TargetHealthDescriptions[*].[Target.Id, TargetHealth.State]'

echo "=== Deployment Log ==="
aws s3 cp s3://<BUCKET>/deployment-log.jsonl - | tail -20
```

### Monitor Application Logs

```bash
# SSH to application instance
ssh -i key.pem ec2-user@<APP_INSTANCE_IP>

# View application logs
docker logs -f devops-app

# View system logs
tail -f /var/log/messages

# Check disk space
df -h
```

### Review Deployment History

```bash
# View recent deployments
aws s3 cp s3://<BUCKET>/deployment-log.jsonl - | \
  jq -r '[.timestamp, .git_sha, .image_tag, .result] | @csv' | \
  tail -20

# Analyze deployment success rate
aws s3 cp s3://<BUCKET>/deployment-log.jsonl - | \
  jq '[.[] | select(.result=="success")] | length' # Total successes
```

## Troubleshooting

### Pipeline Fails to Trigger

1. **Check webhook delivery:**
   ```
   GitHub > Settings > Webhooks > Recent Deliveries
   - Look for failed deliveries
   - Check response status and body
   ```

2. **Verify Jenkins webhook URL:**
   ```
   Jenkins > Manage Jenkins > Configure System > GitHub
   - Test connection with GitHub PAT
   ```

3. **Check Security Groups:**
   ```bash
   aws ec2 describe-security-groups --group-ids <JENKINS_SG> \
     --query 'SecurityGroups[0].IpPermissions'
   ```

### Tests Failing Intermittently

1. **Check parallel execution:**
   - Unit and integration tests may have race conditions
   - Add test isolation (database cleanup between tests)

2. **Review test logs:**
   ```
   Jenkins > Build > Console Output
   - Search for "FAILED" to find specific test
   ```

3. **Increase timeouts:**
   ```groovy
   jest.setTimeout(10000)  // in test files
   ```

### SonarQube Quality Gate Failing

1. **Check coverage:**
   ```
   SonarQube > Projects > <Project> > Quality Gate
   - View exact coverage percentage
   - Identify uncovered lines: Coverage tab
   ```

2. **Review issues:**
   ```
   SonarQube > Issues
   - Filter by severity and status
   - Click issue for detailed explanation
   ```

3. **Adjust Quality Gate:**
   ```
   SonarQube > Administration > Quality Gates > Sonar way
   - Edit conditions based on project needs
   - Add custom metric thresholds
   ```

### Docker Image Scan Fails

1. **Review Trivy report:**
   ```bash
   # Download report from Jenkins
   Jenkins > Build > Artifacts > trivy-report.json
   
   # Analyze
   jq '.[] | select(.Severity=="HIGH")' trivy-report.json
   ```

2. **Update base image:**
   ```dockerfile
   FROM node:18-alpine  # Use latest stable version
   ```

3. **Update dependencies:**
   ```bash
   npm audit fix
   npm install # Updates package-lock.json
   ```

4. **Add to .trivyignore:**
   ```
   CVE-2021-12345
   justification: <your reason>
   ```

### Terraform Plan Shows Unexpected Changes

1. **Check state file:**
   ```bash
   aws s3 ls s3://<BUCKET>/devops-a4/terraform.tfstate
   aws dynamodb scan --table-name terraform-locks
   ```

2. **Refresh state:**
   ```bash
   terraform refresh
   terraform plan
   ```

3. **Review drift:**
   ```bash
   terraform state list
   terraform state show resource.name
   ```

## Maintenance

### Backup Procedures

```bash
# 1. Jenkins backup
ssh ec2-user@<JENKINS_IP>
sudo tar -czf jenkins-backup-$(date +%Y%m%d).tar.gz /var/lib/jenkins
aws s3 cp jenkins-backup-*.tar.gz s3://<BACKUP_BUCKET>/

# 2. SonarQube database backup
docker exec sonarqube mysqldump -u root -p<PASSWORD> sonar > sonar-backup.sql
aws s3 cp sonar-backup.sql s3://<BACKUP_BUCKET>/

# 3. Terraform state backup (auto via S3 versioning)
aws s3api list-object-versions \
  --bucket <BUCKET> \
  --prefix "devops-a4/terraform.tfstate"
```

### Log Rotation

```bash
# Jenkins logs
sudo su - jenkins
cd logs
gzip *.log  # Compress old logs
aws s3 sync . s3://<LOG_BUCKET>/jenkins-logs/

# Application logs
docker exec devops-app sh -c 'gzip access.log'
docker cp devops-app:/app/access.log.gz .
```

### Plugin Updates

1. **Check for updates:**
   - Jenkins > Manage Jenkins > Manage Plugins > Updates

2. **Update safely:**
   - Schedule during low-traffic period
   - Create backup first
   - Test on staging branch first

3. **Monitor after update:**
   - Check Jenkins logs
   - Verify pipelines still run
   - Review plugin changelogs for breaking changes

### Certificate Renewal (if using HTTPS)

```bash
# Jenkins SSL certificate (if configured)
# SonarQube SSL certificate (if configured)

# Typically handled by AWS Certificate Manager
aws acm list-certificates
aws acm describe-certificate --certificate-arn <ARN>
```

## Contacts and Escalation

For critical issues:

1. **Team Lead:** <contact>
2. **AWS Support:** <support_plan_details>
3. **Jenkins Community:** https://www.jenkins.io/support/
4. **SonarQube Support:** https://www.sonarsource.com/support/

## Documentation Links

- [Jenkins Documentation](https://www.jenkins.io/doc/)
- [SonarQube Docs](https://docs.sonarqube.org/)
- [AWS EC2 Documentation](https://docs.aws.amazon.com/ec2/)
- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
