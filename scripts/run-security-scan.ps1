#!/usr/bin/env pwsh
# Security Vulnerability Scanning Script
# Task 8.1: Run vulnerability scanning with Trivy
# Validates Requirements: 17.3, 17.5

param(
    [string]$DebianImage = "npm-unified:debian",
    [string]$AlpineImage = "npm-unified:alpine",
    [string]$OutputDir = "security-reports",
    [switch]$SkipDebianScan = $false,
    [switch]$SkipAlpineScan = $false,
    [switch]$Verbose = $false
)

$ErrorActionPreference = "Stop"

# Color output functions
function Write-Success { param($Message) Write-Host "✓ $Message" -ForegroundColor Green }
function Write-Info { param($Message) Write-Host "ℹ $Message" -ForegroundColor Cyan }
function Write-Warning { param($Message) Write-Host "⚠ $Message" -ForegroundColor Yellow }
function Write-Failure { param($Message) Write-Host "✗ $Message" -ForegroundColor Red }

# Create output directory
if (-not (Test-Path $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir | Out-Null
    Write-Info "Created output directory: $OutputDir"
}

$timestamp = Get-Date -Format "yyyyMMdd-HHmmss"

# Check if Trivy is installed
Write-Info "Checking for Trivy installation..."
try {
    $trivyVersion = docker run --rm aquasec/trivy:latest --version 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Success "Trivy is available via Docker"
        if ($Verbose) {
            Write-Host $trivyVersion
        }
    }
} catch {
    Write-Failure "Trivy is not available. Please ensure Docker is running."
    exit 1
}

# Function to scan an image
function Scan-Image {
    param(
        [string]$ImageName,
        [string]$ImageType
    )
    
    Write-Info "Scanning $ImageType image: $ImageName"
    
    # Check if image exists
    $imageExists = docker images -q $ImageName 2>$null
    if (-not $imageExists) {
        Write-Warning "Image $ImageName not found. Skipping scan."
        return $null
    }
    
    $reportFile = Join-Path $OutputDir "${ImageType}-scan-${timestamp}.json"
    $reportTxt = Join-Path $OutputDir "${ImageType}-scan-${timestamp}.txt"
    
    # Run Trivy scan with JSON output
    Write-Info "Running Trivy scan (JSON format)..."
    docker run --rm -v /var/run/docker.sock:/var/run/docker.sock `
        aquasec/trivy:latest image --format json --output /tmp/report.json $ImageName 2>&1 | Out-Null
    
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "Trivy scan failed for $ImageName"
        return $null
    }
    
    # Get the JSON output from the container
    $containerId = docker create aquasec/trivy:latest
    docker cp "${containerId}:/tmp/report.json" $reportFile 2>$null
    docker rm $containerId 2>$null | Out-Null
    
    # Run Trivy scan with table output for human readability
    Write-Info "Running Trivy scan (table format)..."
    docker run --rm -v /var/run/docker.sock:/var/run/docker.sock `
        aquasec/trivy:latest image --format table $ImageName > $reportTxt 2>&1
    
    if (Test-Path $reportFile) {
        Write-Success "Scan completed for $ImageType image"
        Write-Info "JSON report: $reportFile"
        Write-Info "Text report: $reportTxt"
        return $reportFile
    } else {
        Write-Warning "Failed to generate report for $ImageType image"
        return $null
    }
}

# Function to parse vulnerability counts from JSON
function Get-VulnerabilityCounts {
    param([string]$JsonFile)
    
    if (-not (Test-Path $JsonFile)) {
        return @{
            CRITICAL = 0
            HIGH = 0
            MEDIUM = 0
            LOW = 0
            UNKNOWN = 0
            Total = 0
        }
    }
    
    try {
        $scanData = Get-Content $JsonFile -Raw | ConvertFrom-Json
        $counts = @{
            CRITICAL = 0
            HIGH = 0
            MEDIUM = 0
            LOW = 0
            UNKNOWN = 0
        }
        
        foreach ($result in $scanData.Results) {
            if ($result.Vulnerabilities) {
                foreach ($vuln in $result.Vulnerabilities) {
                    $severity = $vuln.Severity
                    if ($counts.ContainsKey($severity)) {
                        $counts[$severity]++
                    }
                }
            }
        }
        
        $counts.Total = $counts.CRITICAL + $counts.HIGH + $counts.MEDIUM + $counts.LOW + $counts.UNKNOWN
        return $counts
    } catch {
        Write-Warning "Failed to parse JSON file: $_"
        return @{
            CRITICAL = 0
            HIGH = 0
            MEDIUM = 0
            LOW = 0
            UNKNOWN = 0
            Total = 0
        }
    }
}

# Scan Debian image
$debianReport = $null
if (-not $SkipDebianScan) {
    Write-Host "`n=== Scanning Debian Image ===" -ForegroundColor Cyan
    $debianReport = Scan-Image -ImageName $DebianImage -ImageType "debian"
} else {
    Write-Info "Skipping Debian image scan"
}

# Scan Alpine image
$alpineReport = $null
if (-not $SkipAlpineScan) {
    Write-Host "`n=== Scanning Alpine Image ===" -ForegroundColor Cyan
    $alpineReport = Scan-Image -ImageName $AlpineImage -ImageType "alpine"
} else {
    Write-Info "Skipping Alpine image scan"
}

# Compare results
Write-Host "`n=== Vulnerability Comparison ===" -ForegroundColor Cyan

$debianCounts = if ($debianReport) { Get-VulnerabilityCounts -JsonFile $debianReport } else { $null }
$alpineCounts = if ($alpineReport) { Get-VulnerabilityCounts -JsonFile $alpineReport } else { $null }

if ($debianCounts -and $alpineCounts) {
    Write-Host "`nVulnerability Counts by Severity:" -ForegroundColor White
    Write-Host ("=" * 60)
    Write-Host ("{0,-15} {1,15} {2,15} {3,15}" -f "Severity", "Debian", "Alpine", "Difference")
    Write-Host ("=" * 60)
    
    foreach ($severity in @("CRITICAL", "HIGH", "MEDIUM", "LOW", "UNKNOWN")) {
        $debianCount = $debianCounts[$severity]
        $alpineCount = $alpineCounts[$severity]
        $diff = $alpineCount - $debianCount
        $diffStr = if ($diff -gt 0) { "+$diff" } elseif ($diff -lt 0) { "$diff" } else { "0" }
        
        $color = switch ($severity) {
            "CRITICAL" { "Red" }
            "HIGH" { "Yellow" }
            "MEDIUM" { "Cyan" }
            "LOW" { "Gray" }
            default { "White" }
        }
        
        Write-Host ("{0,-15} {1,15} {2,15} {3,15}" -f $severity, $debianCount, $alpineCount, $diffStr) -ForegroundColor $color
    }
    
    Write-Host ("=" * 60)
    Write-Host ("{0,-15} {1,15} {2,15} {3,15}" -f "TOTAL", $debianCounts.Total, $alpineCounts.Total, ($alpineCounts.Total - $debianCounts.Total)) -ForegroundColor White
    Write-Host ("=" * 60)
    
    # Validation: Check if Alpine introduces new critical/high vulnerabilities
    Write-Host "`n=== Validation Results ===" -ForegroundColor Cyan
    
    $criticalHighDebian = $debianCounts.CRITICAL + $debianCounts.HIGH
    $criticalHighAlpine = $alpineCounts.CRITICAL + $alpineCounts.HIGH
    
    if ($criticalHighAlpine -le $criticalHighDebian) {
        Write-Success "Alpine image does not introduce new critical/high vulnerabilities"
        Write-Info "Debian: $criticalHighDebian critical/high vulnerabilities"
        Write-Info "Alpine: $criticalHighAlpine critical/high vulnerabilities"
    } else {
        Write-Warning "Alpine image has more critical/high vulnerabilities than Debian"
        Write-Warning "Debian: $criticalHighDebian critical/high vulnerabilities"
        Write-Warning "Alpine: $criticalHighAlpine critical/high vulnerabilities"
        Write-Warning "Difference: +$($criticalHighAlpine - $criticalHighDebian) critical/high vulnerabilities"
    }
    
    # Overall security posture
    if ($alpineCounts.Total -le $debianCounts.Total) {
        Write-Success "Alpine image has equal or better overall security posture"
    } else {
        Write-Info "Alpine image has more total vulnerabilities, but this may include low-severity issues"
    }
    
} elseif ($alpineCounts) {
    Write-Host "`nAlpine Image Vulnerability Counts:" -ForegroundColor White
    Write-Host ("=" * 40)
    foreach ($severity in @("CRITICAL", "HIGH", "MEDIUM", "LOW", "UNKNOWN")) {
        Write-Host ("{0,-15} {1,15}" -f $severity, $alpineCounts[$severity])
    }
    Write-Host ("=" * 40)
    Write-Host ("{0,-15} {1,15}" -f "TOTAL", $alpineCounts.Total)
    Write-Host ("=" * 40)
} elseif ($debianCounts) {
    Write-Host "`nDebian Image Vulnerability Counts:" -ForegroundColor White
    Write-Host ("=" * 40)
    foreach ($severity in @("CRITICAL", "HIGH", "MEDIUM", "LOW", "UNKNOWN")) {
        Write-Host ("{0,-15} {1,15}" -f $severity, $debianCounts[$severity])
    }
    Write-Host ("=" * 40)
    Write-Host ("{0,-15} {1,15}" -f "TOTAL", $debianCounts.Total)
    Write-Host ("=" * 40)
}

# Generate summary report
$summaryFile = Join-Path $OutputDir "security-scan-summary-${timestamp}.md"
$summary = @"
# Security Vulnerability Scan Summary

**Scan Date:** $(Get-Date -Format "yyyy-MM-dd HH:mm:ss")
**Task:** 8.1 - Run vulnerability scanning
**Requirements:** 17.3, 17.5

## Images Scanned

- **Debian Image:** $DebianImage
- **Alpine Image:** $AlpineImage

## Vulnerability Counts

| Severity | Debian | Alpine | Difference |
|----------|--------|--------|------------|
"@

if ($debianCounts -and $alpineCounts) {
    foreach ($severity in @("CRITICAL", "HIGH", "MEDIUM", "LOW", "UNKNOWN")) {
        $diff = $alpineCounts[$severity] - $debianCounts[$severity]
        $diffStr = if ($diff -gt 0) { "+$diff" } elseif ($diff -lt 0) { "$diff" } else { "0" }
        $summary += "| $severity | $($debianCounts[$severity]) | $($alpineCounts[$severity]) | $diffStr |`n"
    }
    $totalDiff = $alpineCounts.Total - $debianCounts.Total
    $totalDiffStr = if ($totalDiff -gt 0) { "+$totalDiff" } elseif ($totalDiff -lt 0) { "$totalDiff" } else { "0" }
    $summary += "| **TOTAL** | **$($debianCounts.Total)** | **$($alpineCounts.Total)** | **$totalDiffStr** |`n"
}

$summary += @"

## Validation Results

"@

if ($debianCounts -and $alpineCounts) {
    $criticalHighDebian = $debianCounts.CRITICAL + $debianCounts.HIGH
    $criticalHighAlpine = $alpineCounts.CRITICAL + $alpineCounts.HIGH
    
    if ($criticalHighAlpine -le $criticalHighDebian) {
        $summary += "✓ **PASS**: Alpine image does not introduce new critical/high vulnerabilities`n"
        $summary += "  - Debian: $criticalHighDebian critical/high vulnerabilities`n"
        $summary += "  - Alpine: $criticalHighAlpine critical/high vulnerabilities`n"
    } else {
        $summary += "⚠ **WARNING**: Alpine image has more critical/high vulnerabilities`n"
        $summary += "  - Debian: $criticalHighDebian critical/high vulnerabilities`n"
        $summary += "  - Alpine: $criticalHighAlpine critical/high vulnerabilities`n"
        $summary += "  - Difference: +$($criticalHighAlpine - $criticalHighDebian)`n"
    }
    
    if ($alpineCounts.Total -le $debianCounts.Total) {
        $summary += "`n✓ Alpine image has equal or better overall security posture`n"
    } else {
        $summary += "`nℹ Alpine image has more total vulnerabilities (may include low-severity issues)`n"
    }
}

$summary += @"

## Report Files

- Debian JSON: $(if ($debianReport) { Split-Path $debianReport -Leaf } else { "N/A" })
- Debian Text: $(if ($debianReport) { (Split-Path $debianReport -Leaf) -replace '\.json$', '.txt' } else { "N/A" })
- Alpine JSON: $(if ($alpineReport) { Split-Path $alpineReport -Leaf } else { "N/A" })
- Alpine Text: $(if ($alpineReport) { (Split-Path $alpineReport -Leaf) -replace '\.json$', '.txt' } else { "N/A" })

## Notes

- Vulnerability data is provided by Trivy's vulnerability database
- Severity levels: CRITICAL > HIGH > MEDIUM > LOW > UNKNOWN
- Focus should be on critical and high severity vulnerabilities
- Some vulnerabilities may be false positives or have mitigations in place

"@

$summary | Out-File -FilePath $summaryFile -Encoding UTF8
Write-Success "Summary report saved to: $summaryFile"

Write-Host "`n=== Security Scan Complete ===" -ForegroundColor Green
Write-Host "All reports saved to: $OutputDir" -ForegroundColor Cyan
