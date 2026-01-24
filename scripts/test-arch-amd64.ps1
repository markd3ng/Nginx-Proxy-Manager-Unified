#!/usr/bin/env pwsh
# Test script for Task 9.1: Build and test amd64 architecture image

param(
    [string]$ImageTag = "npm-unified:alpine-amd64-test",
    [switch]$SkipBuild = $false,
    [switch]$QuickTest = $false
)

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Task 9.1: Build and Test amd64 Architecture" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path

# Call the main multi-arch test script with amd64 only
& "$scriptDir/test-multi-arch.ps1" `
    -Architecture "amd64" `
    -ImageTag $ImageTag `
    -SkipBuild:$SkipBuild `
    -QuickTest:$QuickTest

exit $LASTEXITCODE
