# Jenkins Shared Library Setup Instructions

This document explains how to create and configure the Jenkins Shared Library for reusable Groovy code.

## Overview

The Jenkins Shared Library is a separate GitHub repository containing reusable Groovy code that can be imported into any Jenkinsfile using the `@Library` annotation. This promotes code reuse, consistency, and maintainability across all pipelines.

## Repository Structure

```
jenkins-shared-library/
├── README.md
├── vars/
│   ├── notifySlack.groovy
│   ├── buildAndPushImage.groovy
│   ├── runSonarScan.groovy
│   └── deployBlueGreen.groovy
├── src/
│   ├── org/
│   │   └── devops/
│   │       ├── NotificationService.groovy
│   │       └── DockerHelper.groovy
└── resources/
    └── templates/
```

## Step 1: Create GitHub Repository

1. Create a new private GitHub repository named `jenkins-shared-library`
2. Clone the repository locally
3. Create the standard directory structure:

```bash
mkdir -p vars src/org/devops resources/templates
touch README.md
```

## Step 2: Create Groovy Classes (src/org/devops/)

### NotificationService.groovy

```groovy
package org.devops

class NotificationService {
    def script
    
    NotificationService(def script) {
        this.script = script
    }
    
    def sendSlack(Map config) {
        // Validate required parameters
        if (!config.message) {
            error("Slack message is required")
        }
        
        def webhook = config.webhook ?: script.env.SLACK_WEBHOOK
        def channel = config.channel ?: '#devops'
        def color = config.color ?: 'good'
        
        def payload = [
            channel: channel,
            attachments: [[
                color: color,
                text: config.message,
                footer: "Jenkins Build #${script.env.BUILD_NUMBER}",
                ts: System.currentTimeMillis() / 1000
            ]]
        ]
        
        def jsonPayload = groovy.json.JsonOutput.toJson(payload)
        
        script.sh """
            curl -X POST "${webhook}" \
                -H 'Content-Type: application/json' \
                -d '${jsonPayload}'
        """
    }
    
    def sendEmail(Map config) {
        if (!config.to || !config.subject || !config.body) {
            error("Email: 'to', 'subject', and 'body' are required")
        }
        
        script.emailext(
            to: config.to,
            subject: config.subject,
            body: config.body,
            mimeType: 'text/html'
        )
    }
}
```

### DockerHelper.groovy

```groovy
package org.devops

class DockerHelper {
    def script
    def registry
    def imageName
    
    DockerHelper(def script) {
        this.script = script
    }
    
    def buildImage(Map config) {
        if (!config.name || !config.tag) {
            error("Docker build: 'name' and 'tag' are required")
        }
        
        this.imageName = config.name
        this.registry = config.registry ?: ''
        
        def fullImageName = this.registry ? "${this.registry}/${config.name}" : config.name
        def dockerfile = config.dockerfile ?: 'Dockerfile'
        def context = config.context ?: '.'
        def buildArgs = config.buildArgs ?: [:]
        
        def buildArgsString = buildArgs.collect { k, v -> "--build-arg ${k}=${v}" }.join(' ')
        
        script.sh """
            echo "Building Docker image: ${fullImageName}:${config.tag}"
            docker build -t ${fullImageName}:${config.tag} \
                ${buildArgsString} \
                -f ${dockerfile} \
                ${context}
        """
    }
    
    def pushImage(Map config) {
        if (!config.tag) {
            error("Docker push: 'tag' is required")
        }
        
        def fullImageName = this.registry ? "${this.registry}/${this.imageName}" : this.imageName
        
        script.sh """
            echo "Pushing image to registry: ${fullImageName}:${config.tag}"
            docker push ${fullImageName}:${config.tag}
        """
    }
}
```

## Step 3: Create Global Variables (vars/)

### notifySlack.groovy

```groovy
def call(Map config) {
    def notificationService = new org.devops.NotificationService(this)
    notificationService.sendSlack(config)
}
```

### buildAndPushImage.groovy

```groovy
def call(Map config) {
    if (!config.name || !config.tag) {
        error("buildAndPushImage: 'name' and 'tag' parameters required")
    }
    
    def dockerHelper = new org.devops.DockerHelper(this)
    dockerHelper.buildImage(config)
    
    if (config.push) {
        dockerHelper.pushImage(config)
    }
}
```

### runSonarScan.groovy

```groovy
def call(Map config) {
    if (!config.projectKey) {
        error("runSonarScan: 'projectKey' parameter required")
    }
    
    sh """
        sonar-scanner \
            -Dsonar.projectKey=${config.projectKey} \
            -Dsonar.sources=${config.sources ?: 'src'} \
            -Dsonar.tests=${config.tests ?: 'tests'} \
            -Dsonar.host.url=${config.serverUrl ?: env.SONAR_SERVER_URL}
    """
}
```

## Step 4: Create README.md

```markdown
# Jenkins Shared Library

Reusable Groovy library for Jenkins pipelines.

## Global Variables (Steps)

### notifySlack(Map config)
Sends Slack notifications.

Parameters:
- `message` (required): Message text
- `webhook` (optional): Slack webhook URL
- `channel` (optional): Channel name
- `color` (optional): Message color

Example:
```groovy
@Library('jenkins-shared-library') _
notifySlack(message: 'Build started', channel: '#ci')
```

### buildAndPushImage(Map config)
Builds and optionally pushes Docker images.

Parameters:
- `name` (required): Image name
- `tag` (required): Image tag
- `registry` (optional): Registry URL
- `push` (optional): Push to registry

Example:
```groovy
@Library('jenkins-shared-library') _
buildAndPushImage(name: 'myapp', tag: 'v1.0', push: true)
```

### runSonarScan(Map config)
Runs SonarQube analysis.

Parameters:
- `projectKey` (required): SonarQube project key
- `sources` (optional): Source code path
- `serverUrl` (optional): SonarQube URL

Example:
```groovy
@Library('jenkins-shared-library') _
runSonarScan(projectKey: 'myapp')
```

## Groovy Classes

### NotificationService
Handles notifications (Slack, email, etc).

### DockerHelper
Handles Docker operations (build, push, pull).
```

## Step 5: Register Library in Jenkins

1. Go to **Manage Jenkins > System > Global Pipeline Libraries**
2. Click **Add**
3. Configure:
   - Name: `jenkins-shared-library`
   - Default version: `main`
   - Load implicitly: ❌ (unchecked)
   - Modern SCM: ✓ (checked)
   - Select GitHub source
   - Repository: `your-username/jenkins-shared-library`
   - Credentials: GitHub PAT

4. Click **Save**

## Step 6: Use in Jenkinsfile

```groovy
@Library('jenkins-shared-library') _

pipeline {
    stages {
        stage('Notify') {
            steps {
                notifySlack(message: 'Build started')
            }
        }
        
        stage('Docker') {
            steps {
                buildAndPushImage(name: 'myapp', tag: 'v1.0')
            }
        }
        
        stage('SonarQube') {
            steps {
                runSonarScan(projectKey: 'myapp')
            }
        }
    }
}
```

## Best Practices

1. **Load implicitly disabled**: Force explicit `@Library` usage
2. **Version control**: Always tag releases
3. **Code review**: Have PRs reviewed before merging to main
4. **Documentation**: Keep README updated with all available variables
5. **Error handling**: Validate all required parameters
6. **Secrets**: Never log sensitive data

## Testing

Test library locally:

```bash
# Install Groovy
brew install groovy

# Run tests
groovy -cp src tests/test_*.groovy
```

## Troubleshooting

### Library not found
- Verify name matches Jenkins configuration
- Check branch name is `main`
- Verify GitHub credentials in Jenkins

### Permission denied
- Check GitHub PAT scopes include `repo` access
- Verify Jenkins can access the repository

### Symbol not found
- Ensure `@Library('jenkins-shared-library') _` is at pipeline top
- Verify class is in `src/org/devops/` structure
