#!/usr/bin/env pwsh
# Test script for Task 9.2: Build and test arm64 architecture image

param(
    [string]$ImageTag = "npm-unified:alpine-arm64-test",
    [switch]$SkipBuild = $false,
    [switch]$QuickTest = $false
)

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Task 9.2: Build and Test arm64 Architecture" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path

# Call the main multi-arch test script with arm64 only
& "$scriptDir/test-multi-arch.ps1" `
    -Architecture "arm64" `
    -ImageTag $ImageTag `
    -SkipBuild:$SkipBuild `
    -QuickTest:$QuickTest

exit $LASTEXITCODE
