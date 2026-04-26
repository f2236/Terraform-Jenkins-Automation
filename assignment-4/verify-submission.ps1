#!/usr/bin/env pwsh
# Assignment 4 - Submission Verification Script
# Run this before final submission to verify all files are present

Write-Host "╔════════════════════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║   ASSIGNMENT 4 - SUBMISSION VERIFICATION                  ║" -ForegroundColor Cyan
Write-Host "╚════════════════════════════════════════════════════════════╝" -ForegroundColor Cyan
Write-Host ""

$projectRoot = Get-Location
$checklist = @{
    "Critical" = @()
    "Task1" = @()
    "Task2" = @()
    "Task3" = @()
    "Task4" = @()
    "Task5" = @()
    "Task6" = @()
    "Task7" = @()
    "Documentation" = @()
    "Security" = @()
}

# Helper function to check file exists
function Test-FileExists {
    param([string]$Path, [string]$Type = "File")
    
    if (Test-Path $Path) {
        $item = Get-Item $Path
        if ($Type -eq "File" -and $item.PSIsContainer) {
            return $false
        }
        if ($Type -eq "Directory" -and -not $item.PSIsContainer) {
            return $false
        }
        return $true
    }
    return $false
}

# Helper function to check content
function Test-FileContains {
    param([string]$Path, [string]$SearchString)
    
    if (Test-Path $Path) {
        $content = Get-Content $Path -Raw -ErrorAction SilentlyContinue
        return $content -like "*$SearchString*"
    }
    return $false
}

Write-Host "CHECKING TASK 1: Jenkins Installation" -ForegroundColor Green
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Green

$task1Files = @{
    "jenkins/plugins.txt" = "Pipeline"
    "jenkins/setup.md" = "Jenkins controller"
    "jenkins/controller/main.tf" = "aws_instance"
    "jenkins/controller/variables.tf" = "vpc_id"
    "jenkins/controller/outputs.tf" = "jenkins_controller_ip"
    "jenkins/controller/user-data-controller.sh" = "Jenkins"
    "jenkins/controller/user-data-agent.sh" = "agent"
}

foreach ($file in $task1Files.Keys) {
    $exists = Test-FileExists (Join-Path $projectRoot "assignment-4" $file) "File"
    if ($exists) {
        $contains = Test-FileContains (Join-Path $projectRoot "assignment-4" $file) $task1Files[$file]
        if ($contains) {
            Write-Host "  ✓ $file (contains keyword)" -ForegroundColor Green
            $checklist["Task1"] += $file
        } else {
            Write-Host "  ⚠ $file (exists but may be incomplete)" -ForegroundColor Yellow
        }
    } else {
        Write-Host "  ✗ $file (MISSING)" -ForegroundColor Red
    }
}

Write-Host ""
Write-Host "CHECKING TASK 2: Declarative Pipeline" -ForegroundColor Green
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Green

$task2Files = @{
    "app/src/index.js" = "express"
    "app/Dockerfile" = "FROM"
    "app/package.json" = "jest"
    "app/tests/math.unit.test.js" = "test"
    "app/tests/health.unit.test.js" = "test"
    "app/tests/api.integration.test.js" = "test"
    "pipelines/Jenkinsfile" = "pipeline"
}

foreach ($file in $task2Files.Keys) {
    $fullPath = Join-Path $projectRoot "assignment-4" $file
    $exists = Test-FileExists $fullPath "File"
    if ($exists) {
        $contains = Test-FileContains $fullPath $task2Files[$file]
        if ($contains) {
            Write-Host "  ✓ $file" -ForegroundColor Green
            $checklist["Task2"] += $file
        } else {
            Write-Host "  ⚠ $file (exists but content may be incomplete)" -ForegroundColor Yellow
        }
    } else {
        Write-Host "  ✗ $file (MISSING)" -ForegroundColor Red
    }
}

# Check for key Jenkinsfile stages
if (Test-FileExists (Join-Path $projectRoot "assignment-4" "pipelines/Jenkinsfile")) {
    $jf = Get-Content (Join-Path $projectRoot "assignment-4" "pipelines/Jenkinsfile") -Raw
    $stages = @("Checkout", "Build", "Test", "Package", "Deploy")
    $stageCount = 0
    foreach ($stage in $stages) {
        if ($jf -like "*stage('$stage')*" -or $jf -like "*stage(`"$stage`")*") {
            $stageCount++
        }
    }
    Write-Host "  ✓ Jenkinsfile has $stageCount/$($stages.Count) expected stages" -ForegroundColor Green
}

Write-Host ""
Write-Host "CHECKING TASK 3: Shared Library" -ForegroundColor Green
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Green

# Note: Shared library is in separate repo
Write-Host "  ℹ Shared library should be in separate 'jenkins-shared-library' repository" -ForegroundColor Cyan
Write-Host "  Check for:" -ForegroundColor Cyan
Write-Host "    - vars/notifySlack.groovy" -ForegroundColor Cyan
Write-Host "    - vars/buildAndPushImage.groovy" -ForegroundColor Cyan
Write-Host "    - src/org/yourteam/NotificationService.groovy" -ForegroundColor Cyan
Write-Host "    - src/org/yourteam/DockerHelper.groovy" -ForegroundColor Cyan
Write-Host "    - README.md in shared library repo" -ForegroundColor Cyan

Write-Host ""
Write-Host "CHECKING TASK 4: SonarQube" -ForegroundColor Green
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Green

$jf = Get-Content (Join-Path $projectRoot "assignment-4" "pipelines/Jenkinsfile") -Raw -ErrorAction SilentlyContinue
if ($jf -like "*withSonarQubeEnv*") {
    Write-Host "  ✓ Jenkinsfile contains withSonarQubeEnv step" -ForegroundColor Green
} else {
    Write-Host "  ✗ Jenkinsfile missing withSonarQubeEnv step" -ForegroundColor Red
}

if ($jf -like "*waitForQualityGate*") {
    Write-Host "  ✓ Jenkinsfile contains waitForQualityGate step" -ForegroundColor Green
} else {
    Write-Host "  ✗ Jenkinsfile missing waitForQualityGate step" -ForegroundColor Red
}

Write-Host ""
Write-Host "CHECKING TASK 5: Docker and ECR" -ForegroundColor Green
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Green

$task5Files = @{
    "app/Dockerfile" = "FROM.*AS"
    ".trivyignore" = ""
}

foreach ($file in $task5Files.Keys) {
    $fullPath = Join-Path $projectRoot "assignment-4" $file
    if ($file -eq ".trivyignore") {
        if (Test-Path $fullPath) {
            Write-Host "  ✓ $file (present)" -ForegroundColor Green
        } else {
            Write-Host "  ⚠ $file (optional but recommended)" -ForegroundColor Yellow
        }
    } else {
        $exists = Test-FileExists $fullPath "File"
        if ($exists) {
            if ($file -eq "app/Dockerfile") {
                $df = Get-Content $fullPath -Raw
                if ($df -match "FROM.*AS.*FROM") {
                    Write-Host "  ✓ Dockerfile has multi-stage build" -ForegroundColor Green
                } else {
                    Write-Host "  ⚠ Dockerfile may not have proper multi-stage build" -ForegroundColor Yellow
                }
            }
        }
    }
}

Write-Host ""
Write-Host "CHECKING TASK 6: Terraform CI/CD" -ForegroundColor Green
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Green

$task6Files = @{
    "pipelines/infra-pipeline" = "terraform"
}

foreach ($file in $task6Files.Keys) {
    $fullPath = Join-Path $projectRoot "assignment-4" $file
    if (Test-FileExists $fullPath "File") {
        Write-Host "  ✓ $file" -ForegroundColor Green
    } else {
        Write-Host "  ✗ $file (MISSING)" -ForegroundColor Red
    }
}

Write-Host ""
Write-Host "CHECKING TASK 7: Blue-Green Deployment" -ForegroundColor Green
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Green

$task7Files = @{
    "pipelines/deploy-blue-green" = "blue"
    "pipelines/rollback-blue-green" = "traffic"
    "terraform/blue-green/main.tf" = "aws_autoscaling_group"
}

foreach ($file in $task7Files.Keys) {
    $fullPath = Join-Path $projectRoot "assignment-4" $file
    $exists = Test-FileExists $fullPath "File"
    if ($exists) {
        $contains = Test-FileContains $fullPath $task7Files[$file]
        if ($contains) {
            Write-Host "  ✓ $file" -ForegroundColor Green
        } else {
            Write-Host "  ⚠ $file (exists but may be incomplete)" -ForegroundColor Yellow
        }
    } else {
        Write-Host "  ✗ $file (MISSING)" -ForegroundColor Red
    }
}

Write-Host ""
Write-Host "CHECKING DOCUMENTATION" -ForegroundColor Green
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Green

$docFiles = @{
    "README.md" = "Team"
    "ASSIGNMENT_COMPLETE.md" = "Project"
    "FILE_INVENTORY.md" = "file"
    "QUICKSTART.md" = "Prerequisites"
    "SHARED_LIBRARY_SETUP.md" = "library"
    "observability/runbook.md" = ""
}

foreach ($file in $docFiles.Keys) {
    $fullPath = Join-Path $projectRoot "assignment-4" $file
    if (Test-FileExists $fullPath "File") {
        Write-Host "  ✓ $file" -ForegroundColor Green
    } else {
        Write-Host "  ✗ $file (MISSING)" -ForegroundColor Red
    }
}

Write-Host ""
Write-Host "CHECKING SECURITY" -ForegroundColor Green
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Green

# Check for secrets in files
$secretPatterns = @(
    @{ pattern = "AKIA.*"; description = "AWS Access Key" }
    @{ pattern = "aws_secret_access_key.*="; description = "AWS Secret" }
    @{ pattern = "slack_webhook.*http"; description = "Slack Webhook URL" }
    @{ pattern = "github_token.*ghp_"; description = "GitHub Token" }
)

Write-Host "  Scanning for exposed secrets..." -ForegroundColor Yellow

$filesWithSecrets = @()
Get-ChildItem -Path (Join-Path $projectRoot "assignment-4") -Recurse -File -ErrorAction SilentlyContinue | 
    Where-Object { $_.Extension -in @(".tf", ".md", ".groovy", ".sh", ".json", ".yml", ".yaml") } |
    ForEach-Object {
        $fileContent = Get-Content $_.FullName -Raw -ErrorAction SilentlyContinue
        foreach ($secretPattern in $secretPatterns) {
            if ($fileContent -match $secretPattern.pattern) {
                $filesWithSecrets += @{
                    file = $_.FullName.Replace($projectRoot, ".")
                    type = $secretPattern.description
                }
            }
        }
    }

if ($filesWithSecrets.Count -eq 0) {
    Write-Host "  ✓ No obvious secrets found in repository" -ForegroundColor Green
} else {
    Write-Host "  ✗ POTENTIAL SECRETS FOUND:" -ForegroundColor Red
    foreach ($secret in $filesWithSecrets) {
        Write-Host "    - $($secret.file): $($secret.type)" -ForegroundColor Red
    }
    Write-Host ""
    Write-Host "  ⚠ CRITICAL: Do not commit files with secrets!" -ForegroundColor Red
}

# Check for ignored files
$gitignore = Join-Path $projectRoot "assignment-4" ".gitignore"
if (Test-Path $gitignore) {
    Write-Host "  ✓ .gitignore file present" -ForegroundColor Green
    $ignoreContent = Get-Content $gitignore -Raw
    $criticalIgnores = @("*.tfstate", "*.env", ".terraform/", "*.key", "*.pem")
    $missing = @()
    foreach ($ignore in $criticalIgnores) {
        if ($ignoreContent -notlike "*$ignore*") {
            $missing += $ignore
        }
    }
    if ($missing.Count -gt 0) {
        Write-Host "  ⚠ Consider adding to .gitignore: $($missing -join ', ')" -ForegroundColor Yellow
    }
} else {
    Write-Host "  ⚠ .gitignore file not found" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "CHECKING GIT STATUS" -ForegroundColor Green
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Green

$gitStatus = git -C (Join-Path $projectRoot "assignment-4") status --short 2>$null
if ($null -eq $gitStatus) {
    Write-Host "  ⚠ Not a git repository (from script location)" -ForegroundColor Yellow
} else {
    if ($gitStatus) {
        Write-Host "  ⚠ Uncommitted changes:" -ForegroundColor Yellow
        $gitStatus | ForEach-Object { Write-Host "    $_" -ForegroundColor Yellow }
    } else {
        Write-Host "  ✓ All changes committed" -ForegroundColor Green
    }
}

# Check for final tag
$tags = git -C (Join-Path $projectRoot "assignment-4") tag 2>$null
if ($tags -like "*assignment-4-final*") {
    Write-Host "  ✓ Final submission tag 'assignment-4-final' exists" -ForegroundColor Green
} else {
    Write-Host "  ⚠ Create final tag: git tag assignment-4-final" -ForegroundColor Yellow
    Write-Host "  ⚠ Push tag: git push origin assignment-4-final" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "╔════════════════════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║   VERIFICATION COMPLETE                                   ║" -ForegroundColor Cyan
Write-Host "╚════════════════════════════════════════════════════════════╝" -ForegroundColor Cyan

Write-Host ""
Write-Host "NEXT STEPS:" -ForegroundColor Green
Write-Host "1. Collect all required screenshots (64 screenshots total)" -ForegroundColor Green
Write-Host "2. Create PDF report with proper formatting" -ForegroundColor Green
Write-Host "3. Create ZIP archive with all code files" -ForegroundColor Green
Write-Host "4. Verify no secrets in any committed files" -ForegroundColor Green
Write-Host "5. Tag final commit: git tag assignment-4-final" -ForegroundColor Green
Write-Host "6. Push to GitHub: git push && git push --tags" -ForegroundColor Green
Write-Host ""

