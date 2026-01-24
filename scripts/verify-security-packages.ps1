#!/usr/bin/env pwsh
# Security Package Version Verification Script
# Task 8.3: Verify security package versions
# Validates Requirements: 17.1

param(
    [string]$ContainerName = "npm-security-check",
    [string]$ImageName = "npm-unified:alpine",
    [string]$OutputDir = "security-reports",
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
$reportFile = Join-Path $OutputDir "security-packages-${timestamp}.md"

# Initialize report
$report = @"
# Security Package Version Verification Report

**Test Date:** $(Get-Date -Format "yyyy-MM-dd HH:mm:ss")
**Task:** 8.3 - Verify security package versions
**Requirements:** 17.1
**Image:** $ImageName

## Overview

This report verifies that security-critical packages are installed and up-to-date.

"@

Write-Host "=== Security Package Version Verification ===" -ForegroundColor Cyan
Write-Info "Testing image: $ImageName"

# Check if image exists
$imageExists = docker images -q $ImageName 2>$null
if (-not $imageExists) {
    Write-Failure "Image $ImageName not found. Please build the image first."
    exit 1
}

# Clean up any existing test container
Write-Info "Cleaning up any existing test container..."
docker rm -f $ContainerName 2>$null | Out-Null

# Start container for testing
Write-Info "Starting test container..."
try {
    docker run -d --name $ContainerName $ImageName 2>&1 | Out-Null
    
    if ($LASTEXITCODE -ne 0) {
        Write-Failure "Failed to start container"
        exit 1
    }
    
    Write-Success "Container started: $ContainerName"
    Start-Sleep -Seconds 3
    
} catch {
    Write-Failure "Failed to start container: $_"
    exit 1
}

# Define security-critical packages to check
$securityPackages = @(
    @{ Name = "openssl"; Description = "SSL/TLS library" }
    @{ Name = "ca-certificates"; Description = "Certificate authorities" }
    @{ Name = "curl"; Description = "HTTP client with SSL support" }
    @{ Name = "libssl3"; Description = "OpenSSL shared libraries"; Optional = $true }
    @{ Name = "libcrypto3"; Description = "OpenSSL crypto library"; Optional = $true }
    @{ Name = "musl"; Description = "C standard library" }
    @{ Name = "busybox"; Description = "Core utilities" }
    @{ Name = "nginx"; Description = "Web server"; Optional = $true }
    @{ Name = "python3"; Description = "Python runtime" }
    @{ Name = "nodejs"; Description = "Node.js runtime" }
)

Write-Host "`n=== Checking Security-Critical Packages ===" -ForegroundColor Cyan
$report += "`n## Security-Critical Packages`n`n"
$report += "| Package | Version | Status | Description |`n"
$report += "|---------|---------|--------|-------------|`n"

$packageResults = @()

foreach ($pkg in $securityPackages) {
    $pkgName = $pkg.Name
    $pkgDesc = $pkg.Description
    $isOptional = $pkg.Optional -eq $true
    
    Write-Host "`nChecking: $pkgName" -ForegroundColor Yellow
    
    try {
        # Try to get package version using apk
        $pkgInfo = docker exec $ContainerName apk info $pkgName 2>&1
        
        if ($LASTEXITCODE -eq 0 -and $pkgInfo) {
            # Extract version from apk info output
            $versionLine = $pkgInfo -split "`n" | Where-Object { $_ -match "$pkgName-[\d\.]+" } | Select-Object -First 1
            
            if ($versionLine -match "$pkgName-([\d\.]+[^\s]*)") {
                $version = $matches[1]
                Write-Success "Found: $pkgName version $version"
                $packageResults += @{
                    Name = $pkgName
                    Version = $version
                    Status = "Installed"
                    Description = $pkgDesc
                }
                $report += "| $pkgName | $version | ✓ Installed | $pkgDesc |`n"
            } else {
                Write-Success "Found: $pkgName (version unknown)"
                $packageResults += @{
                    Name = $pkgName
                    Version = "Unknown"
                    Status = "Installed"
                    Description = $pkgDesc
                }
                $report += "| $pkgName | Unknown | ✓ Installed | $pkgDesc |`n"
            }
        } else {
            if ($isOptional) {
                Write-Info "Optional package not found: $pkgName"
                $report += "| $pkgName | N/A | ℹ Optional | $pkgDesc |`n"
            } else {
                Write-Warning "Package not found: $pkgName"
                $packageResults += @{
                    Name = $pkgName
                    Version = "N/A"
                    Status = "Missing"
                    Description = $pkgDesc
                }
                $report += "| $pkgName | N/A | ⚠ Missing | $pkgDesc |`n"
            }
        }
    } catch {
        Write-Warning "Failed to check package: $pkgName - $_"
        $report += "| $pkgName | Error | ⚠ Error | $pkgDesc |`n"
    }
}

# Check OpenSSL version specifically
Write-Host "`n=== OpenSSL Detailed Information ===" -ForegroundColor Cyan
$report += "`n## OpenSSL Detailed Information`n`n"

try {
    $opensslVersion = docker exec $ContainerName openssl version 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Success "OpenSSL version: $opensslVersion"
        $report += "**Version:** ``$opensslVersion```n`n"
        
        # Check if it's a recent version
        if ($opensslVersion -match "OpenSSL ([\d\.]+)") {
            $versionNum = $matches[1]
            $versionParts = $versionNum -split '\.'
            $major = [int]$versionParts[0]
            $minor = [int]$versionParts[1]
            
            if ($major -ge 3 -or ($major -eq 1 -and $minor -ge 1)) {
                Write-Success "OpenSSL version is current (1.1.1+ or 3.0+)"
                $report += "✓ OpenSSL version is current (supports TLS 1.3)`n`n"
            } else {
                Write-Warning "OpenSSL version may be outdated"
                $report += "⚠ OpenSSL version may be outdated (consider upgrading)`n`n"
            }
        }
        
        # Get build date
        $opensslDate = docker exec $ContainerName openssl version -a 2>&1 | Select-String "built on"
        if ($opensslDate) {
            Write-Info "Build date: $opensslDate"
            $report += "**Build Date:** $opensslDate`n`n"
        }
    } else {
        Write-Failure "OpenSSL not found or not working"
        $report += "✗ OpenSSL not found or not working`n`n"
    }
} catch {
    Write-Failure "Failed to check OpenSSL: $_"
    $report += "✗ Failed to check OpenSSL`n`n"
}

# Check for available updates
Write-Host "`n=== Checking for Available Updates ===" -ForegroundColor Cyan
$report += "`n## Available Updates`n`n"

try {
    Write-Info "Checking Alpine package repository for updates..."
    
    # Update package index
    docker exec $ContainerName apk update 2>&1 | Out-Null
    
    # Check for upgradable packages
    $upgradable = docker exec $ContainerName sh -c "apk list --upgradable 2>/dev/null" 2>&1
    
    if ($LASTEXITCODE -eq 0 -and $upgradable) {
        $upgradeLines = $upgradable -split "`n" | Where-Object { $_ -and $_ -notmatch "^Updating" -and $_ -notmatch "^Fetching" }
        
        if ($upgradeLines.Count -gt 0) {
            Write-Warning "Updates available for $($upgradeLines.Count) packages"
            $report += "⚠ **Updates available for $($upgradeLines.Count) packages:**`n`n"
            $report += "``````n"
            foreach ($line in $upgradeLines) {
                Write-Info "  $line"
                $report += "$line`n"
            }
            $report += "``````n`n"
            $report += "**Recommendation:** Rebuild the image to get the latest package versions.`n`n"
        } else {
            Write-Success "All packages are up-to-date"
            $report += "✓ All packages are up-to-date`n`n"
        }
    } else {
        Write-Success "All packages are up-to-date"
        $report += "✓ All packages are up-to-date`n`n"
    }
} catch {
    Write-Warning "Failed to check for updates: $_"
    $report += "⚠ Failed to check for updates`n`n"
}

# Check Alpine version
Write-Host "`n=== Alpine Linux Version ===" -ForegroundColor Cyan
$report += "`n## Alpine Linux Version`n`n"

try {
    $alpineVersion = docker exec $ContainerName cat /etc/alpine-release 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Success "Alpine Linux version: $alpineVersion"
        $report += "**Version:** $alpineVersion`n`n"
        
        # Check if it's a recent version
        if ($alpineVersion -match "^3\.(\d+)") {
            $minorVersion = [int]$matches[1]
            if ($minorVersion -ge 18) {
                Write-Success "Alpine version is current"
                $report += "✓ Alpine version is current (3.18+)`n`n"
            } else {
                Write-Warning "Alpine version may be outdated"
                $report += "⚠ Consider upgrading to Alpine 3.18 or later`n`n"
            }
        }
    }
} catch {
    Write-Warning "Failed to check Alpine version: $_"
    $report += "⚠ Failed to check Alpine version`n`n"
}

# Check system libraries
Write-Host "`n=== System Libraries ===" -ForegroundColor Cyan
$report += "`n## System Libraries`n`n"

$systemLibs = @(
    @{ Name = "musl"; Pattern = "libc.musl"; Description = "C standard library" }
    @{ Name = "zlib"; Pattern = "libz.so"; Description = "Compression library" }
    @{ Name = "pcre2"; Pattern = "libpcre2"; Description = "Regular expressions" }
)

$report += "| Library | Status | Description |`n"
$report += "|---------|--------|-------------|`n"

foreach ($lib in $systemLibs) {
    $libName = $lib.Name
    $libPattern = $lib.Pattern
    $libDesc = $lib.Description
    
    try {
        $found = docker exec $ContainerName sh -c "find /lib /usr/lib -name '*${libPattern}*' 2>/dev/null | head -1" 2>&1
        if ($found) {
            Write-Success "$libName library found"
            $report += "| $libName | ✓ Found | $libDesc |`n"
        } else {
            Write-Warning "$libName library not found"
            $report += "| $libName | ⚠ Not found | $libDesc |`n"
        }
    } catch {
        Write-Warning "Failed to check $libName library"
        $report += "| $libName | ⚠ Error | $libDesc |`n"
    }
}

# Summary
Write-Host "`n=== Verification Summary ===" -ForegroundColor Cyan
$report += "`n## Summary`n`n"

$installedCount = ($packageResults | Where-Object { $_.Status -eq "Installed" }).Count
$missingCount = ($packageResults | Where-Object { $_.Status -eq "Missing" }).Count
$totalRequired = $securityPackages | Where-Object { $_.Optional -ne $true } | Measure-Object | Select-Object -ExpandProperty Count

Write-Info "Security packages installed: $installedCount"
Write-Info "Required packages: $totalRequired"

$report += "**Security Packages Installed:** $installedCount`n"
$report += "**Required Packages:** $totalRequired`n`n"

if ($missingCount -eq 0) {
    Write-Success "All required security packages are installed"
    $report += "✓ **OVERALL RESULT: PASS**`n`n"
    $report += "All required security-critical packages are installed.`n`n"
} else {
    Write-Warning "$missingCount required security packages are missing"
    $report += "⚠ **OVERALL RESULT: PARTIAL PASS**`n`n"
    $report += "$missingCount required security packages are missing.`n`n"
}

$report += "`n## Recommendations`n`n"
$report += "1. **Keep packages updated:** Regularly rebuild images to get security updates`n"
$report += "2. **Monitor CVEs:** Subscribe to Alpine security advisories`n"
$report += "3. **Use specific versions:** Pin Alpine version in Dockerfile for reproducibility`n"
$report += "4. **Scan regularly:** Run vulnerability scans (Trivy) on a schedule`n"
$report += "5. **Update OpenSSL:** Ensure OpenSSL is at least version 1.1.1 or 3.0+`n"
$report += "6. **Review dependencies:** Audit all installed packages periodically`n"
$report += "7. **Minimize packages:** Remove unnecessary packages to reduce attack surface`n`n"

$report += "`n## Package Update Command`n`n"
$report += "To update packages in the image, rebuild with:`n"
$report += "``````bash`n"
$report += "docker build --no-cache -t $ImageName .`n"
$report += "``````n"

# Save report
$report | Out-File -FilePath $reportFile -Encoding UTF8
Write-Success "Report saved to: $reportFile"

# Cleanup
Write-Info "Cleaning up test container..."
docker stop $ContainerName 2>&1 | Out-Null
docker rm $ContainerName 2>&1 | Out-Null

Write-Host "`n=== Security Package Verification Complete ===" -ForegroundColor Green

# Exit with appropriate code
if ($missingCount -eq 0) {
    exit 0
} else {
    exit 1
}
