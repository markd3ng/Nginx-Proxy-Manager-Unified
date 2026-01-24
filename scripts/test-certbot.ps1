#!/usr/bin/env pwsh
# Test script for Certbot installation verification (Task 5.2)
# Tests: certbot --version and certbot command availability

param(
    [string]$ImageTag = "npm-unified:alpine-test"
)

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Task 5.2: Testing Certbot Installation" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

$testsPassed = 0
$testsFailed = 0
$errors = @()

# Test 1: Verify certbot command is available
Write-Host "[Test 1/2] Checking if certbot command is available..." -ForegroundColor Yellow
try {
    $certbotCheck = docker run --rm $ImageTag sh -c "command -v certbot" 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✓ certbot command is available" -ForegroundColor Green
        Write-Host "  Path: $certbotCheck" -ForegroundColor Gray
        $testsPassed++
    } else {
        Write-Host "✗ certbot command not found" -ForegroundColor Red
        $errors += "certbot command not available"
        $testsFailed++
    }
} catch {
    Write-Host "✗ certbot availability check threw exception: $_" -ForegroundColor Red
    $errors += "certbot check exception: $_"
    $testsFailed++
}
Write-Host ""

# Test 2: Verify certbot --version
Write-Host "[Test 2/2] Running certbot --version..." -ForegroundColor Yellow
try {
    $versionOutput = docker run --rm $ImageTag certbot --version 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✓ certbot --version succeeded" -ForegroundColor Green
        Write-Host "  Version: $versionOutput" -ForegroundColor Gray
        
        # Extract version number if possible
        if ($versionOutput -match "certbot\s+(\d+\.\d+\.\d+)") {
            $version = $matches[1]
            Write-Host "  Detected version: $version" -ForegroundColor Gray
        }
        
        $testsPassed++
    } else {
        Write-Host "✗ certbot --version failed with exit code $LASTEXITCODE" -ForegroundColor Red
        Write-Host "  Output: $versionOutput" -ForegroundColor Red
        $errors += "certbot --version failed: $versionOutput"
        $testsFailed++
    }
} catch {
    Write-Host "✗ certbot --version threw exception: $_" -ForegroundColor Red
    $errors += "certbot --version exception: $_"
    $testsFailed++
}
Write-Host ""

# Additional check: Verify certbot help works
Write-Host "[Additional Check] Testing certbot help command..." -ForegroundColor Yellow
try {
    $helpOutput = docker run --rm $ImageTag certbot --help 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✓ certbot --help succeeded" -ForegroundColor Green
        Write-Host "  Certbot appears to be fully functional" -ForegroundColor Gray
    } else {
        Write-Host "⚠ certbot --help failed (exit code $LASTEXITCODE)" -ForegroundColor Yellow
        Write-Host "  This may indicate installation issues" -ForegroundColor Yellow
    }
} catch {
    Write-Host "⚠ certbot --help check threw exception: $_" -ForegroundColor Yellow
}
Write-Host ""

# Summary
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Test Summary" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Tests Passed: $testsPassed" -ForegroundColor Green
Write-Host "Tests Failed: $testsFailed" -ForegroundColor $(if ($testsFailed -eq 0) { "Green" } else { "Red" })
Write-Host ""

if ($errors.Count -gt 0) {
    Write-Host "Errors encountered:" -ForegroundColor Red
    foreach ($error in $errors) {
        Write-Host "  - $error" -ForegroundColor Red
    }
    Write-Host ""
}

if ($testsFailed -eq 0) {
    Write-Host "✓ All Certbot tests passed!" -ForegroundColor Green
    Write-Host "  Requirements validated: 8.4" -ForegroundColor Gray
    exit 0
} else {
    Write-Host "✗ Some Certbot tests failed" -ForegroundColor Red
    exit 1
}
