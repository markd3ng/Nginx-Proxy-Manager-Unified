#!/usr/bin/env pwsh
# Master test script for Task 5: Verify Core Functionality
# Runs all subtasks: 5.1, 5.2, 5.3, 5.4

param(
    [string]$ImageTag = "npm-unified:alpine-test",
    [switch]$SkipBuild = $false
)

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Task 5: Verify Core Functionality" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$totalTests = 4
$passedTests = 0
$failedTests = 0

# Build image if not skipping
if (-not $SkipBuild) {
    Write-Host "Building Alpine image..." -ForegroundColor Yellow
    Write-Host "  Image tag: $ImageTag" -ForegroundColor Gray
    
    $buildOutput = docker build -t $ImageTag . 2>&1
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✓ Image built successfully" -ForegroundColor Green
    } else {
        Write-Host "✗ Image build failed" -ForegroundColor Red
        Write-Host "  Please build the image first or use -SkipBuild flag" -ForegroundColor Red
        exit 1
    }
    Write-Host ""
} else {
    Write-Host "Skipping image build (using existing image: $ImageTag)" -ForegroundColor Gray
    
    # Verify image exists
    $imageCheck = docker images -q $ImageTag 2>&1
    if ([string]::IsNullOrEmpty($imageCheck)) {
        Write-Host "✗ Image $ImageTag not found" -ForegroundColor Red
        Write-Host "  Please build the image first" -ForegroundColor Red
        exit 1
    }
    Write-Host ""
}

# Task 5.1: Test Nginx Binary
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Subtask 5.1: Test Nginx Binary" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

& "$scriptDir/test-nginx-binary.ps1" -ImageTag $ImageTag

if ($LASTEXITCODE -eq 0) {
    Write-Host ""
    Write-Host "✓ Subtask 5.1 PASSED" -ForegroundColor Green
    $passedTests++
} else {
    Write-Host ""
    Write-Host "✗ Subtask 5.1 FAILED" -ForegroundColor Red
    $failedTests++
}
Write-Host ""
Write-Host ""

# Task 5.2: Test Certbot
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Subtask 5.2: Test Certbot Installation" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

& "$scriptDir/test-certbot.ps1" -ImageTag $ImageTag

if ($LASTEXITCODE -eq 0) {
    Write-Host ""
    Write-Host "✓ Subtask 5.2 PASSED" -ForegroundColor Green
    $passedTests++
} else {
    Write-Host ""
    Write-Host "✗ Subtask 5.2 FAILED" -ForegroundColor Red
    $failedTests++
}
Write-Host ""
Write-Host ""

# Task 5.3: Test s6-overlay
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Subtask 5.3: Test s6-overlay Compatibility" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

& "$scriptDir/test-s6-overlay.ps1" -ImageTag $ImageTag

if ($LASTEXITCODE -eq 0) {
    Write-Host ""
    Write-Host "✓ Subtask 5.3 PASSED" -ForegroundColor Green
    $passedTests++
} else {
    Write-Host ""
    Write-Host "✗ Subtask 5.3 FAILED" -ForegroundColor Red
    $failedTests++
}
Write-Host ""
Write-Host ""

# Task 5.4: Test Integration
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Subtask 5.4: Run Integration Tests" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

& "$scriptDir/test-integration.ps1" -ImageTag $ImageTag

if ($LASTEXITCODE -eq 0) {
    Write-Host ""
    Write-Host "✓ Subtask 5.4 PASSED" -ForegroundColor Green
    $passedTests++
} else {
    Write-Host ""
    Write-Host "✗ Subtask 5.4 FAILED" -ForegroundColor Red
    $failedTests++
}
Write-Host ""
Write-Host ""

# Final Summary
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Task 5: Final Summary" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Total Subtasks: $totalTests" -ForegroundColor White
Write-Host "Passed: $passedTests" -ForegroundColor Green
Write-Host "Failed: $failedTests" -ForegroundColor $(if ($failedTests -eq 0) { "Green" } else { "Red" })
Write-Host ""

if ($failedTests -eq 0) {
    Write-Host "✓✓✓ ALL TESTS PASSED ✓✓✓" -ForegroundColor Green
    Write-Host ""
    Write-Host "Task 5 'Verify Core Functionality' completed successfully!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Requirements validated:" -ForegroundColor Gray
    Write-Host "  - 10.1, 10.4, 10.6 (Nginx binary)" -ForegroundColor Gray
    Write-Host "  - 8.4 (Certbot)" -ForegroundColor Gray
    Write-Host "  - 9.4 (s6-overlay)" -ForegroundColor Gray
    Write-Host "  - 12.2, 12.3, 12.4 (Integration tests)" -ForegroundColor Gray
    Write-Host ""
    exit 0
} else {
    Write-Host "✗✗✗ SOME TESTS FAILED ✗✗✗" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please review the failed tests above and fix any issues." -ForegroundColor Red
    Write-Host ""
    exit 1
}
