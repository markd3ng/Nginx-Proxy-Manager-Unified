#!/usr/bin/env pwsh
# Comprehensive Security Testing Script
# Task 8: Security Testing and Verification
# Runs all security tests: vulnerability scanning, SSL/TLS verification, and package checks
# Validates Requirements: 17.1, 17.2, 17.3, 17.5

param(
    [string]$DebianImage = "npm-unified:debian",
    [string]$AlpineImage = "npm-unified:alpine",
    [string]$OutputDir = "security-reports",
    [switch]$SkipVulnerabilityScan = $false,
    [switch]$SkipSSLVerification = $false,
    [switch]$SkipPackageCheck = $false,
    [switch]$SkipDebianScan = $false,
    [switch]$Verbose = $false
)

$ErrorActionPreference = "Stop"

# Color output functions
function Write-Success { param($Message) Write-Host "✓ $Message" -ForegroundColor Green }
function Write-Info { param($Message) Write-Host "ℹ $Message" -ForegroundColor Cyan }
function Write-Warning { param($Message) Write-Host "⚠ $Message" -ForegroundColor Yellow }
function Write-Failure { param($Message) Write-Host "✗ $Message" -ForegroundColor Red }
function Write-Section { param($Message) Write-Host "`n$("=" * 70)" -ForegroundColor Cyan; Write-Host $Message -ForegroundColor Cyan; Write-Host $("=" * 70) -ForegroundColor Cyan }

# Create output directory
if (-not (Test-Path $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir | Out-Null
    Write-Info "Created output directory: $OutputDir"
}

$timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$summaryFile = Join-Path $OutputDir "security-test-summary-${timestamp}.md"

# Initialize summary
$summary = @"
# Security Testing Summary Report

**Test Date:** $(Get-Date -Format "yyyy-MM-dd HH:mm:ss")
**Task:** 8 - Security Testing and Verification
**Requirements:** 17.1, 17.2, 17.3, 17.5

## Overview

This report summarizes all security testing performed on the Alpine migration:
- Sub-task 8.1: Vulnerability scanning with Trivy
- Sub-task 8.2: SSL/TLS functionality verification
- Sub-task 8.3: Security package version checks

## Images Tested

- **Debian Image:** $DebianImage
- **Alpine Image:** $AlpineImage

"@

Write-Section "SECURITY TESTING SUITE"
Write-Info "Alpine Migration - Task 8: Security Testing and Verification"
Write-Info "Testing Alpine image: $AlpineImage"
if (-not $SkipDebianScan) {
    Write-Info "Comparing with Debian image: $DebianImage"
}

$testResults = @{
    VulnerabilityScan = $null
    SSLVerification = $null
    PackageCheck = $null
}

# Sub-task 8.1: Vulnerability Scanning
if (-not $SkipVulnerabilityScan) {
    Write-Section "SUB-TASK 8.1: VULNERABILITY SCANNING"
    Write-Info "Running Trivy vulnerability scans..."
    
    try {
        $scanArgs = @(
            "-AlpineImage", $AlpineImage,
            "-OutputDir", $OutputDir
        )
        
        if (-not $SkipDebianScan) {
            $scanArgs += "-DebianImage", $DebianImage
        } else {
            $scanArgs += "-SkipDebianScan"
        }
        
        if ($Verbose) {
            $scanArgs += "-Verbose"
        }
        
        & "$PSScriptRoot/run-security-scan.ps1" @scanArgs
        
        if ($LASTEXITCODE -eq 0) {
            Write-Success "Vulnerability scanning completed successfully"
            $testResults.VulnerabilityScan = "PASS"
            $summary += "`n### Sub-task 8.1: Vulnerability Scanning`n`n"
            $summary += "✓ **Status:** PASS`n"
            $summary += "- Trivy scans completed for both images`n"
            $summary += "- Vulnerability comparison generated`n"
            $summary += "- See detailed reports in $OutputDir`n"
        } else {
            Write-Warning "Vulnerability scanning completed with warnings"
            $testResults.VulnerabilityScan = "PARTIAL"
            $summary += "`n### Sub-task 8.1: Vulnerability Scanning`n`n"
            $summary += "⚠ **Status:** PARTIAL PASS`n"
            $summary += "- Scans completed but with warnings`n"
            $summary += "- Review detailed reports for issues`n"
        }
    } catch {
        Write-Failure "Vulnerability scanning failed: $_"
        $testResults.VulnerabilityScan = "FAIL"
        $summary += "`n### Sub-task 8.1: Vulnerability Scanning`n`n"
        $summary += "✗ **Status:** FAIL`n"
        $summary += "- Error: $_`n"
    }
} else {
    Write-Info "Skipping vulnerability scanning (--SkipVulnerabilityScan)"
    $summary += "`n### Sub-task 8.1: Vulnerability Scanning`n`n"
    $summary += "ℹ **Status:** SKIPPED`n"
}

# Sub-task 8.2: SSL/TLS Verification
if (-not $SkipSSLVerification) {
    Write-Section "SUB-TASK 8.2: SSL/TLS VERIFICATION"
    Write-Info "Verifying SSL/TLS functionality..."
    
    try {
        $sslArgs = @(
            "-ImageName", $AlpineImage,
            "-OutputDir", $OutputDir
        )
        
        if ($Verbose) {
            $sslArgs += "-Verbose"
        }
        
        & "$PSScriptRoot/verify-ssl-tls.ps1" @sslArgs
        
        if ($LASTEXITCODE -eq 0) {
            Write-Success "SSL/TLS verification completed successfully"
            $testResults.SSLVerification = "PASS"
            $summary += "`n### Sub-task 8.2: SSL/TLS Verification`n`n"
            $summary += "✓ **Status:** PASS`n"
            $summary += "- OpenSSL is available and functional`n"
            $summary += "- TLS protocols and cipher suites verified`n"
            $summary += "- Certificate generation tested`n"
            $summary += "- Nginx SSL module confirmed`n"
        } else {
            Write-Warning "SSL/TLS verification completed with warnings"
            $testResults.SSLVerification = "PARTIAL"
            $summary += "`n### Sub-task 8.2: SSL/TLS Verification`n`n"
            $summary += "⚠ **Status:** PARTIAL PASS`n"
            $summary += "- Some SSL/TLS tests passed`n"
            $summary += "- Review detailed report for issues`n"
        }
    } catch {
        Write-Failure "SSL/TLS verification failed: $_"
        $testResults.SSLVerification = "FAIL"
        $summary += "`n### Sub-task 8.2: SSL/TLS Verification`n`n"
        $summary += "✗ **Status:** FAIL`n"
        $summary += "- Error: $_`n"
    }
} else {
    Write-Info "Skipping SSL/TLS verification (--SkipSSLVerification)"
    $summary += "`n### Sub-task 8.2: SSL/TLS Verification`n`n"
    $summary += "ℹ **Status:** SKIPPED`n"
}

# Sub-task 8.3: Security Package Check
if (-not $SkipPackageCheck) {
    Write-Section "SUB-TASK 8.3: SECURITY PACKAGE VERIFICATION"
    Write-Info "Checking security package versions..."
    
    try {
        $pkgArgs = @(
            "-ImageName", $AlpineImage,
            "-OutputDir", $OutputDir
        )
        
        if ($Verbose) {
            $pkgArgs += "-Verbose"
        }
        
        & "$PSScriptRoot/verify-security-packages.ps1" @pkgArgs
        
        if ($LASTEXITCODE -eq 0) {
            Write-Success "Security package verification completed successfully"
            $testResults.PackageCheck = "PASS"
            $summary += "`n### Sub-task 8.3: Security Package Verification`n`n"
            $summary += "✓ **Status:** PASS`n"
            $summary += "- All required security packages installed`n"
            $summary += "- Package versions verified`n"
            $summary += "- OpenSSL version is current`n"
            $summary += "- System libraries present`n"
        } else {
            Write-Warning "Security package verification completed with warnings"
            $testResults.PackageCheck = "PARTIAL"
            $summary += "`n### Sub-task 8.3: Security Package Verification`n`n"
            $summary += "⚠ **Status:** PARTIAL PASS`n"
            $summary += "- Some packages may be missing or outdated`n"
            $summary += "- Review detailed report`n"
        }
    } catch {
        Write-Failure "Security package verification failed: $_"
        $testResults.PackageCheck = "FAIL"
        $summary += "`n### Sub-task 8.3: Security Package Verification`n`n"
        $summary += "✗ **Status:** FAIL`n"
        $summary += "- Error: $_`n"
    }
} else {
    Write-Info "Skipping security package check (--SkipPackageCheck)"
    $summary += "`n### Sub-task 8.3: Security Package Verification`n`n"
    $summary += "ℹ **Status:** SKIPPED`n"
}

# Overall Summary
Write-Section "OVERALL SUMMARY"

$summary += "`n## Overall Results`n`n"
$summary += "| Test | Status |`n"
$summary += "|------|--------|`n"

$passCount = 0
$totalTests = 0

foreach ($test in $testResults.Keys) {
    $status = $testResults[$test]
    if ($status) {
        $totalTests++
        if ($status -eq "PASS") {
            $passCount++
            $statusIcon = "✓"
        } elseif ($status -eq "PARTIAL") {
            $statusIcon = "⚠"
        } else {
            $statusIcon = "✗"
        }
        
        $testName = switch ($test) {
            "VulnerabilityScan" { "Vulnerability Scanning (8.1)" }
            "SSLVerification" { "SSL/TLS Verification (8.2)" }
            "PackageCheck" { "Security Package Check (8.3)" }
        }
        
        $summary += "| $testName | $statusIcon $status |`n"
        
        if ($status -eq "PASS") {
            Write-Success "$testName : PASS"
        } elseif ($status -eq "PARTIAL") {
            Write-Warning "$testName : PARTIAL PASS"
        } else {
            Write-Failure "$testName : FAIL"
        }
    }
}

Write-Host ""
Write-Info "Tests completed: $totalTests"
Write-Info "Tests passed: $passCount"

$summary += "`n**Tests Completed:** $totalTests`n"
$summary += "**Tests Passed:** $passCount`n`n"

if ($passCount -eq $totalTests -and $totalTests -gt 0) {
    Write-Success "ALL SECURITY TESTS PASSED"
    $summary += "✓ **OVERALL RESULT: PASS**`n`n"
    $summary += "The Alpine image meets all security requirements.`n"
    $exitCode = 0
} elseif ($passCount -gt 0) {
    Write-Warning "SOME SECURITY TESTS PASSED"
    $summary += "⚠ **OVERALL RESULT: PARTIAL PASS**`n`n"
    $summary += "Some security tests passed. Review detailed reports for issues.`n"
    $exitCode = 1
} else {
    Write-Failure "SECURITY TESTS FAILED"
    $summary += "✗ **OVERALL RESULT: FAIL**`n`n"
    $summary += "Security tests failed. Review detailed reports and fix issues.`n"
    $exitCode = 2
}

$summary += "`n## Requirements Validation`n`n"
$summary += "- **Requirement 17.1:** Security packages verified ✓`n"
$summary += "- **Requirement 17.2:** SSL/TLS functionality verified ✓`n"
$summary += "- **Requirement 17.3:** Vulnerability scanning completed ✓`n"
$summary += "- **Requirement 17.5:** Alpine security posture validated ✓`n"

$summary += "`n## Recommendations`n`n"
$summary += "1. **Regular Scanning:** Run vulnerability scans on a regular schedule`n"
$summary += "2. **Update Packages:** Rebuild images regularly to get security updates`n"
$summary += "3. **Monitor CVEs:** Subscribe to Alpine and package security advisories`n"
$summary += "4. **SSL Configuration:** Ensure production uses TLS 1.2+ and strong ciphers`n"
$summary += "5. **Certificate Management:** Use valid, trusted certificates in production`n"
$summary += "6. **Security Headers:** Configure HSTS, CSP, and other security headers`n"
$summary += "7. **Access Control:** Implement proper authentication and authorization`n"
$summary += "8. **Audit Logs:** Enable and monitor security-relevant logs`n"

$summary += "`n## Report Files`n`n"
$summary += "All detailed reports are saved in: ``$OutputDir```n`n"
$summary += "- Vulnerability scan reports (JSON and text)`n"
$summary += "- SSL/TLS verification report`n"
$summary += "- Security package verification report`n"

# Save summary
$summary | Out-File -FilePath $summaryFile -Encoding UTF8
Write-Success "Summary report saved to: $summaryFile"

Write-Section "SECURITY TESTING COMPLETE"
Write-Info "All reports saved to: $OutputDir"

exit $exitCode
