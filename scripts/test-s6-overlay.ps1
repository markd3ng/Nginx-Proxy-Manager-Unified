#!/usr/bin/env pwsh
# Test script for s6-overlay compatibility verification (Task 5.3)
# Tests: s6-overlay installation, service startup, and logs

param(
    [string]$ImageTag = "npm-unified:alpine-test",
    [int]$StartupTimeout = 30
)

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Task 5.3: Testing s6-overlay Compatibility" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

$testsPassed = 0
$testsFailed = 0
$errors = @()
$containerName = "npm-s6-test-$(Get-Random)"

# Test 1: Verify s6-overlay is installed
Write-Host "[Test 1/3] Verifying s6-overlay installation..." -ForegroundColor Yellow
try {
    $s6Check = docker run --rm $ImageTag sh -c "command -v s6-svc && ls -la /init" 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✓ s6-overlay is installed" -ForegroundColor Green
        Write-Host "  s6-svc found and /init exists" -ForegroundColor Gray
        $testsPassed++
    } else {
        Write-Host "✗ s6-overlay installation check failed" -ForegroundColor Red
        $errors += "s6-overlay not properly installed"
        $testsFailed++
    }
} catch {
    Write-Host "✗ s6-overlay check threw exception: $_" -ForegroundColor Red
    $errors += "s6-overlay check exception: $_"
    $testsFailed++
}
Write-Host ""

# Test 2: Start container and verify s6 services start
Write-Host "[Test 2/3] Starting container to verify s6 services..." -ForegroundColor Yellow
Write-Host "  Container name: $containerName" -ForegroundColor Gray
Write-Host "  Startup timeout: $StartupTimeout seconds" -ForegroundColor Gray

try {
    # Start container in background
    $startOutput = docker run -d --name $containerName $ImageTag 2>&1
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✓ Container started successfully" -ForegroundColor Green
        Write-Host "  Container ID: $($startOutput.Substring(0, 12))" -ForegroundColor Gray
        
        # Wait for services to initialize
        Write-Host "  Waiting for services to initialize..." -ForegroundColor Gray
        Start-Sleep -Seconds 5
        
        # Check if container is still running
        $containerStatus = docker inspect --format='{{.State.Running}}' $containerName 2>&1
        
        if ($containerStatus -eq "true") {
            Write-Host "✓ Container is running after initialization" -ForegroundColor Green
            $testsPassed++
        } else {
            Write-Host "✗ Container stopped unexpectedly" -ForegroundColor Red
            $errors += "Container stopped after startup"
            $testsFailed++
        }
    } else {
        Write-Host "✗ Failed to start container" -ForegroundColor Red
        Write-Host "  Output: $startOutput" -ForegroundColor Red
        $errors += "Container start failed: $startOutput"
        $testsFailed++
    }
} catch {
    Write-Host "✗ Container start threw exception: $_" -ForegroundColor Red
    $errors += "Container start exception: $_"
    $testsFailed++
}
Write-Host ""

# Test 3: Check service logs
Write-Host "[Test 3/3] Checking s6 service logs..." -ForegroundColor Yellow

if ($containerStatus -eq "true") {
    try {
        # Get container logs
        $logs = docker logs $containerName 2>&1
        
        Write-Host "  Analyzing logs for s6 initialization..." -ForegroundColor Gray
        
        # Check for s6 initialization messages
        $s6InitFound = $false
        $errorPatterns = @(
            "s6-rc.*failed",
            "s6-supervise.*died",
            "fatal",
            "error.*starting"
        )
        
        if ($logs -match "s6-rc") {
            Write-Host "  ✓ s6-rc initialization messages found" -ForegroundColor Green
            $s6InitFound = $true
        }
        
        # Check for error patterns
        $errorsFound = @()
        foreach ($pattern in $errorPatterns) {
            if ($logs -match $pattern) {
                $errorsFound += $pattern
            }
        }
        
        if ($errorsFound.Count -eq 0) {
            Write-Host "  ✓ No critical errors found in logs" -ForegroundColor Green
            $testsPassed++
        } else {
            Write-Host "  ✗ Errors found in logs:" -ForegroundColor Red
            foreach ($err in $errorsFound) {
                Write-Host "    - Pattern matched: $err" -ForegroundColor Red
            }
            $errors += "Service errors detected in logs"
            $testsFailed++
        }
        
        # Display last 20 lines of logs for reference
        Write-Host ""
        Write-Host "  Last 20 lines of container logs:" -ForegroundColor Gray
        Write-Host "  ----------------------------------------" -ForegroundColor DarkGray
        $logLines = $logs -split "`n"
        $lastLines = $logLines | Select-Object -Last 20
        foreach ($line in $lastLines) {
            Write-Host "  $line" -ForegroundColor DarkGray
        }
        Write-Host "  ----------------------------------------" -ForegroundColor DarkGray
        
    } catch {
        Write-Host "✗ Log check threw exception: $_" -ForegroundColor Red
        $errors += "Log check exception: $_"
        $testsFailed++
    }
} else {
    Write-Host "⚠ Skipping log check - container not running" -ForegroundColor Yellow
}
Write-Host ""

# Cleanup
Write-Host "Cleaning up test container..." -ForegroundColor Gray
try {
    docker stop $containerName 2>&1 | Out-Null
    docker rm $containerName 2>&1 | Out-Null
    Write-Host "✓ Test container cleaned up" -ForegroundColor Green
} catch {
    Write-Host "⚠ Failed to clean up container: $_" -ForegroundColor Yellow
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
    Write-Host "✓ All s6-overlay tests passed!" -ForegroundColor Green
    Write-Host "  Requirements validated: 9.4" -ForegroundColor Gray
    exit 0
} else {
    Write-Host "✗ Some s6-overlay tests failed" -ForegroundColor Red
    exit 1
}
