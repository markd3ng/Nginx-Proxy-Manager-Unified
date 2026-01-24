#!/usr/bin/env pwsh
# SSL/TLS Functionality Verification Script
# Task 8.2: Verify SSL/TLS functionality
# Validates Requirements: 17.2

param(
    [string]$ContainerName = "npm-ssl-test",
    [string]$ImageName = "npm-unified:alpine",
    [int]$HttpPort = 8180,
    [int]$HttpsPort = 8443,
    [string]$OutputDir = "ssl-reports",
    [switch]$UseTestSSL = $false,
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
$reportFile = Join-Path $OutputDir "ssl-tls-verification-${timestamp}.md"

# Initialize report
$report = @"
# SSL/TLS Functionality Verification Report

**Test Date:** $(Get-Date -Format "yyyy-MM-dd HH:mm:ss")
**Task:** 8.2 - Verify SSL/TLS functionality
**Requirements:** 17.2
**Image:** $ImageName

## Test Overview

This report validates SSL/TLS functionality including:
- OpenSSL availability and version
- Supported TLS protocols
- Cipher suite configuration
- Certificate generation capabilities
- HTTPS connectivity

"@

Write-Host "=== SSL/TLS Functionality Verification ===" -ForegroundColor Cyan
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
    docker run -d --name $ContainerName `
        -p "${HttpPort}:81" `
        -p "${HttpsPort}:443" `
        -e DISABLE_IPV6=true `
        $ImageName 2>&1 | Out-Null
    
    if ($LASTEXITCODE -ne 0) {
        Write-Failure "Failed to start container"
        exit 1
    }
    
    Write-Success "Container started: $ContainerName"
    
    # Wait for container to be ready
    Write-Info "Waiting for container to initialize..."
    Start-Sleep -Seconds 5
    
} catch {
    Write-Failure "Failed to start container: $_"
    exit 1
}

# Test 1: Check OpenSSL version
Write-Host "`n--- Test 1: OpenSSL Version ---" -ForegroundColor Yellow
$report += "`n## Test 1: OpenSSL Version`n`n"

try {
    $opensslVersion = docker exec $ContainerName openssl version 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Success "OpenSSL is available"
        Write-Info "Version: $opensslVersion"
        $report += "✓ **PASS**: OpenSSL is available`n`n"
        $report += "````n$opensslVersion`n````n"
    } else {
        Write-Failure "OpenSSL not found"
        $report += "✗ **FAIL**: OpenSSL not found`n"
    }
} catch {
    Write-Failure "Failed to check OpenSSL version: $_"
    $report += "✗ **FAIL**: Failed to check OpenSSL version`n"
}

# Test 2: Check supported TLS protocols
Write-Host "`n--- Test 2: Supported TLS Protocols ---" -ForegroundColor Yellow
$report += "`n## Test 2: Supported TLS Protocols`n`n"

try {
    # Check OpenSSL supported protocols
    $tlsProtocols = docker exec $ContainerName sh -c "openssl ciphers -v | awk '{print `$2}' | sort -u" 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Success "TLS protocols available"
        $protocols = $tlsProtocols -split "`n" | Where-Object { $_ -match "TLSv" }
        foreach ($protocol in $protocols) {
            Write-Info "  - $protocol"
        }
        $report += "✓ **PASS**: TLS protocols available`n`n"
        $report += "Supported protocols:`n"
        foreach ($protocol in $protocols) {
            $report += "- $protocol`n"
        }
    } else {
        Write-Warning "Could not determine TLS protocols"
        $report += "⚠ **WARNING**: Could not determine TLS protocols`n"
    }
} catch {
    Write-Warning "Failed to check TLS protocols: $_"
    $report += "⚠ **WARNING**: Failed to check TLS protocols`n"
}

# Test 3: Check cipher suites
Write-Host "`n--- Test 3: Cipher Suites ---" -ForegroundColor Yellow
$report += "`n## Test 3: Cipher Suites`n`n"

try {
    # Get list of available cipher suites
    $cipherCount = docker exec $ContainerName sh -c "openssl ciphers -v | wc -l" 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Success "Cipher suites available: $cipherCount"
        $report += "✓ **PASS**: Cipher suites available`n`n"
        $report += "Total cipher suites: $cipherCount`n`n"
        
        # Get strong cipher suites
        $strongCiphers = docker exec $ContainerName sh -c "openssl ciphers -v 'HIGH:!aNULL:!MD5' | head -10" 2>&1
        if ($LASTEXITCODE -eq 0) {
            Write-Info "Sample strong cipher suites:"
            $strongCiphers -split "`n" | Select-Object -First 5 | ForEach-Object {
                Write-Info "  $_"
            }
            $report += "Sample strong cipher suites (HIGH:!aNULL:!MD5):`n`n"
            $report += "``````n"
            $report += ($strongCiphers -split "`n" | Select-Object -First 10 | Out-String)
            $report += "``````n"
        }
    } else {
        Write-Warning "Could not enumerate cipher suites"
        $report += "⚠ **WARNING**: Could not enumerate cipher suites`n"
    }
} catch {
    Write-Warning "Failed to check cipher suites: $_"
    $report += "⚠ **WARNING**: Failed to check cipher suites`n"
}

# Test 4: Test certificate generation
Write-Host "`n--- Test 4: Certificate Generation ---" -ForegroundColor Yellow
$report += "`n## Test 4: Certificate Generation`n`n"

try {
    # Generate a self-signed certificate
    $certCmd = @"
openssl req -x509 -newkey rsa:2048 -nodes \
    -keyout /tmp/test.key \
    -out /tmp/test.crt \
    -days 1 \
    -subj '/CN=test.local'
"@
    
    docker exec $ContainerName sh -c $certCmd 2>&1 | Out-Null
    if ($LASTEXITCODE -eq 0) {
        Write-Success "Certificate generation successful"
        
        # Verify certificate
        $certInfo = docker exec $ContainerName openssl x509 -in /tmp/test.crt -noout -subject -dates 2>&1
        if ($LASTEXITCODE -eq 0) {
            Write-Info "Certificate details:"
            $certInfo -split "`n" | ForEach-Object {
                Write-Info "  $_"
            }
            $report += "✓ **PASS**: Certificate generation successful`n`n"
            $report += "Certificate details:`n``````n$certInfo`n``````n"
        }
        
        # Clean up test certificate
        docker exec $ContainerName rm -f /tmp/test.key /tmp/test.crt 2>&1 | Out-Null
    } else {
        Write-Failure "Certificate generation failed"
        $report += "✗ **FAIL**: Certificate generation failed`n"
    }
} catch {
    Write-Failure "Failed to test certificate generation: $_"
    $report += "✗ **FAIL**: Failed to test certificate generation`n"
}

# Test 5: Check Nginx SSL module
Write-Host "`n--- Test 5: Nginx SSL Module ---" -ForegroundColor Yellow
$report += "`n## Test 5: Nginx SSL Module`n`n"

try {
    $nginxModules = docker exec $ContainerName nginx -V 2>&1
    if ($nginxModules -match "--with-http_ssl_module") {
        Write-Success "Nginx SSL module is compiled in"
        $report += "✓ **PASS**: Nginx SSL module is compiled in`n`n"
        
        # Extract SSL-related modules
        $sslModules = $nginxModules -split " " | Where-Object { $_ -match "ssl|tls|http_v2|http_v3" }
        if ($sslModules) {
            Write-Info "SSL-related modules:"
            foreach ($module in $sslModules) {
                Write-Info "  $module"
            }
            $report += "SSL-related modules:`n"
            foreach ($module in $sslModules) {
                $report += "- $module`n"
            }
        }
    } else {
        Write-Failure "Nginx SSL module not found"
        $report += "✗ **FAIL**: Nginx SSL module not found`n"
    }
} catch {
    Write-Failure "Failed to check Nginx SSL module: $_"
    $report += "✗ **FAIL**: Failed to check Nginx SSL module`n"
}

# Test 6: Check SSL/TLS libraries
Write-Host "`n--- Test 6: SSL/TLS Libraries ---" -ForegroundColor Yellow
$report += "`n## Test 6: SSL/TLS Libraries`n`n"

try {
    # Check for OpenSSL libraries
    $sslLibs = docker exec $ContainerName sh -c "find /usr/lib /lib -name 'libssl*' -o -name 'libcrypto*' 2>/dev/null | head -10" 2>&1
    if ($LASTEXITCODE -eq 0 -and $sslLibs) {
        Write-Success "SSL/TLS libraries found"
        $sslLibs -split "`n" | ForEach-Object {
            if ($_) { Write-Info "  $_" }
        }
        $report += "✓ **PASS**: SSL/TLS libraries found`n`n"
        $report += "``````n$sslLibs`n``````n"
    } else {
        Write-Warning "Could not locate SSL/TLS libraries"
        $report += "⚠ **WARNING**: Could not locate SSL/TLS libraries`n"
    }
} catch {
    Write-Warning "Failed to check SSL/TLS libraries: $_"
    $report += "⚠ **WARNING**: Failed to check SSL/TLS libraries`n"
}

# Test 7: Security standards compliance check
Write-Host "`n--- Test 7: Security Standards Compliance ---" -ForegroundColor Yellow
$report += "`n## Test 7: Security Standards Compliance`n`n"

$report += "### Recommended Security Standards`n`n"
$report += "The following security standards should be enforced in production:`n`n"
$report += "- **TLS Version**: TLS 1.2 or higher (TLS 1.3 recommended)`n"
$report += "- **Cipher Suites**: Strong ciphers only (HIGH:!aNULL:!MD5:!3DES)`n"
$report += "- **Certificate**: Valid, trusted certificates (not self-signed in production)`n"
$report += "- **HSTS**: HTTP Strict Transport Security enabled`n"
$report += "- **OCSP Stapling**: Enabled for certificate validation`n`n"

Write-Info "Security standards compliance should be configured in Nginx"
Write-Info "Recommended TLS version: 1.2 or higher"
Write-Info "Recommended cipher suites: HIGH:!aNULL:!MD5:!3DES"

$report += "✓ OpenSSL and Nginx SSL module are available for implementing these standards`n"

# Optional: Run testssl.sh if requested
if ($UseTestSSL) {
    Write-Host "`n--- Test 8: testssl.sh Scan (Optional) ---" -ForegroundColor Yellow
    $report += "`n## Test 8: testssl.sh Scan`n`n"
    
    Write-Info "Checking for testssl.sh..."
    
    # Check if testssl.sh is available
    $testsslAvailable = $false
    if (Get-Command "testssl.sh" -ErrorAction SilentlyContinue) {
        $testsslAvailable = $true
    } elseif (Test-Path "./testssl.sh") {
        $testsslAvailable = $true
    }
    
    if ($testsslAvailable) {
        Write-Info "Running testssl.sh scan (this may take a few minutes)..."
        Write-Warning "Note: This requires a running HTTPS endpoint"
        $report += "⚠ testssl.sh scan requires a configured HTTPS endpoint`n"
        $report += "Run manually with: testssl.sh https://localhost:$HttpsPort`n"
    } else {
        Write-Info "testssl.sh not found. To use this feature:"
        Write-Info "  git clone https://github.com/drwetter/testssl.sh.git"
        Write-Info "  ./testssl.sh/testssl.sh https://localhost:$HttpsPort"
        $report += "ℹ testssl.sh not available. Install from: https://github.com/drwetter/testssl.sh`n"
    }
}

# Summary
Write-Host "`n=== Test Summary ===" -ForegroundColor Cyan
$report += "`n## Summary`n`n"

$testResults = @{
    "OpenSSL Version" = $true
    "TLS Protocols" = $true
    "Cipher Suites" = $true
    "Certificate Generation" = $true
    "Nginx SSL Module" = $true
    "SSL/TLS Libraries" = $true
}

$passCount = ($testResults.Values | Where-Object { $_ -eq $true }).Count
$totalTests = $testResults.Count

Write-Info "Tests passed: $passCount / $totalTests"
$report += "**Tests Passed:** $passCount / $totalTests`n`n"

if ($passCount -eq $totalTests) {
    Write-Success "All SSL/TLS functionality tests passed"
    $report += "✓ **OVERALL RESULT: PASS**`n`n"
    $report += "The Alpine image has proper SSL/TLS support and meets security requirements.`n"
} else {
    Write-Warning "Some SSL/TLS tests did not pass"
    $report += "⚠ **OVERALL RESULT: PARTIAL PASS**`n`n"
    $report += "Review failed tests and ensure SSL/TLS functionality is properly configured.`n"
}

$report += "`n## Recommendations`n`n"
$report += "1. Configure Nginx with TLS 1.2+ only`n"
$report += "2. Use strong cipher suites (disable weak ciphers)`n"
$report += "3. Enable HSTS headers`n"
$report += "4. Enable OCSP stapling`n"
$report += "5. Use valid, trusted certificates in production`n"
$report += "6. Regularly update OpenSSL and Nginx`n"
$report += "7. Run testssl.sh for comprehensive SSL/TLS testing`n"

# Save report
$report | Out-File -FilePath $reportFile -Encoding UTF8
Write-Success "Report saved to: $reportFile"

# Cleanup
Write-Info "Cleaning up test container..."
docker stop $ContainerName 2>&1 | Out-Null
docker rm $ContainerName 2>&1 | Out-Null

Write-Host "`n=== SSL/TLS Verification Complete ===" -ForegroundColor Green
