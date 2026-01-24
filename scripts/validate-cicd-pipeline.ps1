#!/usr/bin/env pwsh
# validate-cicd-pipeline.ps1
# Script to validate CI/CD pipeline configuration and test results

param(
    [Parameter(Mandatory=$false)]
    [string]$WorkflowRunId = "",
    
    [Parameter(Mandatory=$false)]
    [string]$Branch = "main",
    
    [Parameter(Mandatory=$false)]
    [switch]$CheckImages = $false,
    
    [Parameter(Mandatory=$false)]
    [switch]$DetailedOutput = $false
)

$ErrorActionPreference = "Continue"
$ProgressPreference = "SilentlyContinue"

# Colors for output
$ColorReset = "`e[0m"
$ColorRed = "`e[31m"
$ColorGreen = "`e[32m"
$ColorYellow = "`e[33m"
$ColorBlue = "`e[34m"
$ColorCyan = "`e[36m"

function Write-Header {
    param([string]$Message)
    Write-Host "`n$ColorCyan=== $Message ===$ColorReset`n"
}

function Write-Success {
    param([string]$Message)
    Write-Host "$ColorGreen✅ $Message$ColorReset"
}

function Write-Error {
    param([string]$Message)
    Write-Host "$ColorRed❌ $Message$ColorReset"
}

function Write-Warning {
    param([string]$Message)
    Write-Host "$ColorYellow⚠️  $Message$ColorReset"
}

function Write-Info {
    param([string]$Message)
    Write-Host "$ColorBlue ℹ️  $Message$ColorReset"
}

# Validation results
$script:TotalChecks = 0
$script:PassedChecks = 0
$script:FailedChecks = 0
$script:WarningChecks = 0

function Test-Check {
    param(
        [string]$Name,
        [bool]$Condition,
        [string]$SuccessMessage = "",
        [string]$FailureMessage = "",
        [bool]$IsWarning = $false
    )
    
    $script:TotalChecks++
    
    if ($Condition) {
        $script:PassedChecks++
        if ($SuccessMessage) {
            Write-Success "$Name - $SuccessMessage"
        } else {
            Write-Success $Name
        }
        return $true
    } else {
        if ($IsWarning) {
            $script:WarningChecks++
            if ($FailureMessage) {
                Write-Warning "$Name - $FailureMessage"
            } else {
                Write-Warning $Name
            }
        } else {
            $script:FailedChecks++
            if ($FailureMessage) {
                Write-Error "$Name - $FailureMessage"
            } else {
                Write-Error $Name
            }
        }
        return $false
    }
}

Write-Header "CI/CD Pipeline Validation"

# Check 1: Validate workflow file exists
Write-Header "Checking Workflow Files"

$workflowFile = ".github/workflows/build.yml"
$testWorkflowFile = ".github/workflows/test.yml"

Test-Check "Build workflow exists" `
    (Test-Path $workflowFile) `
    "Found at $workflowFile" `
    "Not found at $workflowFile"

Test-Check "Test workflow exists" `
    (Test-Path $testWorkflowFile) `
    "Found at $testWorkflowFile" `
    "Not found at $testWorkflowFile"

# Check 2: Validate workflow syntax
Write-Header "Validating Workflow Syntax"

if (Test-Path $workflowFile) {
    try {
        $workflowContent = Get-Content $workflowFile -Raw
        
        # Check for required jobs
        $requiredJobs = @(
            "resolve-versions",
            "build-alpine",
            "build-debian",
            "merge-alpine",
            "merge-debian",
            "merge",
            "test-alpine",
            "test-debian",
            "test"
        )
        
        foreach ($job in $requiredJobs) {
            $pattern = "\s+$job\s*:"
            $hasJob = $workflowContent -match $pattern
            Test-Check "Job '$job' defined" $hasJob
        }
        
        # Check for multi-arch support
        $hasAmd64 = $workflowContent -match "linux/amd64"
        $hasArm64 = $workflowContent -match "linux/arm64"
        
        Test-Check "AMD64 architecture configured" $hasAmd64
        Test-Check "ARM64 architecture configured" $hasArm64
        
        # Check for Alpine tags
        $hasAlpineTags = $workflowContent -match "alpine"
        Test-Check "Alpine tags configured" $hasAlpineTags
        
        # Check for Debian tags
        $hasDebianTags = $workflowContent -match "debian"
        Test-Check "Debian tags configured" $hasDebianTags
        
        # Check for Dockerfile.debian-backup reference
        $hasDebianBackup = $workflowContent -match "Dockerfile\.debian-backup"
        Test-Check "Debian backup Dockerfile referenced" $hasDebianBackup
        
    } catch {
        Write-Error "Failed to parse workflow file: $_"
    }
}

# Check 3: Validate Dockerfiles
Write-Header "Validating Dockerfiles"

$dockerfile = "Dockerfile"
$dockerfileBackup = "Dockerfile.debian-backup"

Test-Check "Alpine Dockerfile exists" `
    (Test-Path $dockerfile) `
    "Found at $dockerfile" `
    "Not found at $dockerfile"

Test-Check "Debian backup Dockerfile exists" `
    (Test-Path $dockerfileBackup) `
    "Found at $dockerfileBackup" `
    "Not found at $dockerfileBackup"

if (Test-Path $dockerfile) {
    $dockerfileContent = Get-Content $dockerfile -Raw
    
    # Check for Alpine base images
    $hasAlpineBase = $dockerfileContent -match "FROM alpine:"
    Test-Check "Alpine base image used" $hasAlpineBase
    
    # Check for apk commands
    $hasApk = $dockerfileContent -match "apk add"
    Test-Check "APK package manager used" $hasApk
}

if (Test-Path $dockerfileBackup) {
    $dockerfileBackupContent = Get-Content $dockerfileBackup -Raw
    
    # Check for Debian base images
    $hasDebianBase = $dockerfileBackupContent -match "FROM debian:"
    Test-Check "Debian base image in backup" $hasDebianBase
    
    # Check for apt commands
    $hasApt = $dockerfileBackupContent -match "apt-get"
    Test-Check "APT package manager in backup" $hasApt
}

# Check 4: Validate documentation
Write-Header "Validating Documentation"

$docs = @(
    "docs/image-tagging-strategy.md",
    "docs/task-10.3-cicd-testing-guide.md",
    "docs/alpine-migration-strategy-decision.md"
)

foreach ($doc in $docs) {
    Test-Check "Documentation exists: $doc" `
        (Test-Path $doc) `
        "" `
        "" `
        $true  # Warning only
}

# Check README for image tag documentation
if (Test-Path "README.md") {
    $readmeContent = Get-Content "README.md" -Raw
    
    $hasAlpineInfo = $readmeContent -match "Alpine"
    $hasDebianInfo = $readmeContent -match "Debian"
    $hasTagInfo = $readmeContent -match "latest-alpine|latest-debian"
    
    Test-Check "README mentions Alpine" $hasAlpineInfo "" "" $true
    Test-Check "README mentions Debian" $hasDebianInfo "" "" $true
    Test-Check "README documents image tags" $hasTagInfo "" "" $true
}

# Check 5: Validate image tags (if requested)
if ($CheckImages) {
    Write-Header "Validating Published Images"
    
    $registry = "ghcr.io"
    $imageName = "markd3ng/nginx-proxy-manager-unified"
    
    $expectedTags = @(
        "latest",
        "latest-alpine",
        "latest-debian",
        "$Branch",
        "$Branch-alpine",
        "$Branch-debian"
    )
    
    foreach ($tag in $expectedTags) {
        $imageRef = "${registry}/${imageName}:${tag}"
        Write-Info "Checking image: $imageRef"
        
        try {
            $result = docker manifest inspect $imageRef 2>&1
            if ($LASTEXITCODE -eq 0) {
                # Parse manifest to check architectures
                $manifest = $result | ConvertFrom-Json
                
                if ($manifest.manifests) {
                    $archs = $manifest.manifests | ForEach-Object { $_.platform.architecture }
                    $hasAmd64 = $archs -contains "amd64"
                    $hasArm64 = $archs -contains "arm64"
                    
                    Test-Check "Image $tag exists" $true "Architectures: $($archs -join ', ')"
                    Test-Check "Image $tag has amd64" $hasAmd64 "" "" $true
                    Test-Check "Image $tag has arm64" $hasArm64 "" "" $true
                } else {
                    Test-Check "Image $tag exists" $true "Single architecture"
                }
            } else {
                Test-Check "Image $tag exists" $false "Not found or not accessible" "" $true
            }
        } catch {
            Test-Check "Image $tag exists" $false "Error checking: $_" "" $true
        }
    }
    
    # Compare image sizes
    Write-Header "Comparing Image Sizes"
    
    try {
        Write-Info "Pulling Alpine image..."
        docker pull "${registry}/${imageName}:latest-alpine" 2>&1 | Out-Null
        
        Write-Info "Pulling Debian image..."
        docker pull "${registry}/${imageName}:latest-debian" 2>&1 | Out-Null
        
        $alpineSize = docker images "${registry}/${imageName}:latest-alpine" --format "{{.Size}}"
        $debianSize = docker images "${registry}/${imageName}:latest-debian" --format "{{.Size}}"
        
        Write-Info "Alpine image size: $alpineSize"
        Write-Info "Debian image size: $debianSize"
        
        # Parse sizes (rough comparison)
        if ($alpineSize -match "(\d+)") {
            $alpineMB = [int]$matches[1]
            if ($debianSize -match "(\d+)") {
                $debianMB = [int]$matches[1]
                $reduction = $debianMB - $alpineMB
                
                Write-Info "Size reduction: ~${reduction}MB"
                
                Test-Check "Alpine smaller than Debian" `
                    ($alpineMB -lt $debianMB) `
                    "Alpine is ${reduction}MB smaller" `
                    "Alpine is not smaller than Debian"
            }
        }
    } catch {
        Write-Warning "Could not compare image sizes: $_"
    }
}

# Check 6: Validate GitHub Actions configuration
Write-Header "Validating GitHub Actions Configuration"

if (Test-Path ".github") {
    Write-Success "GitHub Actions directory exists"
    
    # Check for required secrets (can't actually check values, just document)
    Write-Info "Required secrets (verify in GitHub settings):"
    Write-Info "  - GITHUB_TOKEN (automatic)"
    Write-Info "  - No additional secrets required for GHCR"
    
    # Check for workflow permissions
    if (Test-Path $workflowFile) {
        $workflowContent = Get-Content $workflowFile -Raw
        
        $hasPermissions = $workflowContent -match "permissions:"
        Test-Check "Workflow permissions configured" $hasPermissions "" "" $true
        
        $hasPackagesWrite = $workflowContent -match "packages:\s+write"
        Test-Check "Package write permission set" $hasPackagesWrite "" "" $true
    }
} else {
    Write-Error "GitHub Actions directory not found"
}

# Summary
Write-Header "Validation Summary"

Write-Host ""
Write-Host "Total Checks:   $script:TotalChecks"
Write-Host "Passed:         $ColorGreen$script:PassedChecks$ColorReset"
Write-Host "Failed:         $ColorRed$script:FailedChecks$ColorReset"
Write-Host "Warnings:       $ColorYellow$script:WarningChecks$ColorReset"
Write-Host ""

$successRate = [math]::Round(($script:PassedChecks / $script:TotalChecks) * 100, 2)
Write-Host "Success Rate:   $successRate%"
Write-Host ""

if ($script:FailedChecks -eq 0) {
    Write-Success "All critical checks passed! ✨"
    Write-Host ""
    Write-Info "Next steps:"
    Write-Info "  1. Trigger workflow manually or push to branch"
    Write-Info "  2. Monitor workflow execution in GitHub Actions"
    Write-Info "  3. Verify images are published to GHCR"
    Write-Info "  4. Run integration tests"
    Write-Info "  5. Update documentation with results"
    Write-Host ""
    exit 0
} else {
    Write-Error "Some checks failed. Please review and fix issues."
    Write-Host ""
    Write-Info "Common issues:"
    Write-Info "  - Missing workflow files"
    Write-Info "  - Incorrect job dependencies"
    Write-Info "  - Missing Dockerfile references"
    Write-Info "  - Incomplete documentation"
    Write-Host ""
    exit 1
}
