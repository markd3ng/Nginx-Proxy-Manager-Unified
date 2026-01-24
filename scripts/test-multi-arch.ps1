#!/usr/bin/env pwsh
# Multi-architecture testing script for Task 9
# Tests both amd64 and arm64 architectures

param(
    [string]$Architecture = "all",  # "amd64", "arm64", or "all"
    [string]$ImageTag = "npm-unified:alpine-multiarch-test",
    [switch]$SkipBuild = $false,
    [switch]$QuickTest = $false
)

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Task 9: Multi-Architecture Testing" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$totalArchTests = 0
$passedArchTests = 0
$failedArchTests = 0
$testResults = @{}

# Determine which architectures to test
$architecturesToTest = @()
if ($Architecture -eq "all") {
    $architecturesToTest = @("amd64", "arm64")
} else {
    $architecturesToTest = @($Architecture)
}

Write-Host "Architectures to test: $($architecturesToTest -join ', ')" -ForegroundColor White
Write-Host "Quick test mode: $QuickTest" -ForegroundColor Gray
Write-Host ""

# Function to test a specific architecture
function Test-Architecture {
    param(
        [string]$Arch,
        [string]$Tag,
        [bool]$SkipBuildFlag,
        [bool]$QuickTestFlag
    )
    
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "Testing Architecture: $Arch" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host ""
    
    $archTag = "${Tag}-${Arch}"
    $testsPassed = 0
    $testsFailed = 0
    $archErrors = @()
    
    # Build image for this architecture
    if (-not $SkipBuildFlag) {
        Write-Host "Building $Arch image..." -ForegroundColor Yellow
        Write-Host "  Image tag: $archTag" -ForegroundColor Gray
        Write-Host "  Platform: linux/$Arch" -ForegroundColor Gray
        Write-Host ""
        
        $buildStart = Get-Date
        $buildOutput = docker buildx build `
            --platform "linux/$Arch" `
            --tag $archTag `
            --load `
            . 2>&1
        $buildEnd = Get-Date
        $buildDuration = ($buildEnd - $buildStart).TotalSeconds
        
        if ($LASTEXITCODE -eq 0) {
            Write-Host "✓ Image built successfully" -ForegroundColor Green
            Write-Host "  Build time: $([math]::Round($buildDuration, 2)) seconds" -ForegroundColor Gray
        } else {
            Write-Host "✗ Image build failed" -ForegroundColor Red
            Write-Host "  Build output:" -ForegroundColor Red
            $buildOutput | Select-Object -Last 20 | ForEach-Object {
                Write-Host "    $_" -ForegroundColor Red
            }
            return @{
                Architecture = $Arch
                Passed = 0
                Failed = 1
                Errors = @("Build failed for $Arch")
                BuildTime = $buildDuration
            }
        }
        Write-Host ""
    } else {
        Write-Host "Skipping build (using existing image: $archTag)" -ForegroundColor Gray
        
        # Verify image exists
        $imageCheck = docker images -q $archTag 2>&1
        if ([string]::IsNullOrEmpty($imageCheck)) {
            Write-Host "✗ Image $archTag not found" -ForegroundColor Red
            return @{
                Architecture = $Arch
                Passed = 0
                Failed = 1
                Errors = @("Image not found: $archTag")
                BuildTime = 0
            }
        }
        Write-Host ""
    }
    
    # Verify image architecture
    Write-Host "Verifying image architecture..." -ForegroundColor Yellow
    $imageArch = docker inspect --format='{{.Architecture}}' $archTag 2>&1
    
    if ($imageArch -eq $Arch) {
        Write-Host "✓ Image architecture verified: $imageArch" -ForegroundColor Green
        $testsPassed++
    } else {
        Write-Host "✗ Architecture mismatch: expected $Arch, got $imageArch" -ForegroundColor Red
        $archErrors += "Architecture mismatch"
        $testsFailed++
    }
    Write-Host ""
    
    # Run functional tests
    if ($QuickTestFlag) {
        Write-Host "Running quick functional tests..." -ForegroundColor Yellow
        Write-Host ""
        
        # Quick test: Just verify container starts and basic commands work
        $containerName = "npm-multiarch-quick-test-${Arch}-$(Get-Random)"
        
        try {
            # Start container
            Write-Host "  [1/3] Starting container..." -ForegroundColor Gray
            $startOutput = docker run -d --name $containerName $archTag 2>&1
            
            if ($LASTEXITCODE -eq 0) {
                Write-Host "  ✓ Container started" -ForegroundColor Green
                $testsPassed++
            } else {
                Write-Host "  ✗ Container start failed" -ForegroundColor Red
                $archErrors += "Container start failed"
                $testsFailed++
            }
            
            # Wait a bit for initialization
            Start-Sleep -Seconds 5
            
            # Check if container is running
            Write-Host "  [2/3] Checking container status..." -ForegroundColor Gray
            $containerStatus = docker inspect --format='{{.State.Running}}' $containerName 2>&1
            
            if ($containerStatus -eq "true") {
                Write-Host "  ✓ Container is running" -ForegroundColor Green
                $testsPassed++
            } else {
                Write-Host "  ✗ Container stopped unexpectedly" -ForegroundColor Red
                $archErrors += "Container not running"
                $testsFailed++
                
                # Show logs
                Write-Host "  Container logs:" -ForegroundColor Yellow
                docker logs $containerName 2>&1 | Select-Object -Last 20 | ForEach-Object {
                    Write-Host "    $_" -ForegroundColor DarkGray
                }
            }
            
            # Test nginx binary
            Write-Host "  [3/3] Testing nginx binary..." -ForegroundColor Gray
            $nginxTest = docker exec $containerName nginx -t 2>&1
            
            if ($LASTEXITCODE -eq 0) {
                Write-Host "  ✓ Nginx binary works" -ForegroundColor Green
                $testsPassed++
            } else {
                Write-Host "  ✗ Nginx test failed" -ForegroundColor Red
                $archErrors += "Nginx test failed"
                $testsFailed++
            }
            
        } finally {
            # Cleanup
            docker stop $containerName 2>&1 | Out-Null
            docker rm $containerName 2>&1 | Out-Null
        }
        
        Write-Host ""
        
    } else {
        Write-Host "Running full functional test suite..." -ForegroundColor Yellow
        Write-Host ""
        
        # Run the full core functionality tests
        & "$scriptDir/test-core-functionality.ps1" -ImageTag $archTag -SkipBuild
        
        if ($LASTEXITCODE -eq 0) {
            Write-Host "✓ Full functional tests passed" -ForegroundColor Green
            $testsPassed += 4  # Core functionality has 4 subtasks
        } else {
            Write-Host "✗ Some functional tests failed" -ForegroundColor Red
            $archErrors += "Functional tests failed"
            $testsFailed++
        }
        Write-Host ""
    }
    
    # Return results
    return @{
        Architecture = $Arch
        Passed = $testsPassed
        Failed = $testsFailed
        Errors = $archErrors
        BuildTime = if ($SkipBuildFlag) { 0 } else { $buildDuration }
    }
}

# Test each architecture
foreach ($arch in $architecturesToTest) {
    $totalArchTests++
    
    $result = Test-Architecture `
        -Arch $arch `
        -Tag $ImageTag `
        -SkipBuildFlag $SkipBuild `
        -QuickTestFlag $QuickTest
    
    $testResults[$arch] = $result
    
    if ($result.Failed -eq 0) {
        Write-Host "✓✓✓ Architecture $arch: ALL TESTS PASSED ✓✓✓" -ForegroundColor Green
        $passedArchTests++
    } else {
        Write-Host "✗✗✗ Architecture $arch: SOME TESTS FAILED ✗✗✗" -ForegroundColor Red
        $failedArchTests++
    }
    
    Write-Host ""
    Write-Host ""
}

# Final Summary
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Multi-Architecture Test Summary" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

foreach ($arch in $architecturesToTest) {
    $result = $testResults[$arch]
    Write-Host "Architecture: $arch" -ForegroundColor White
    Write-Host "  Tests Passed: $($result.Passed)" -ForegroundColor Green
    Write-Host "  Tests Failed: $($result.Failed)" -ForegroundColor $(if ($result.Failed -eq 0) { "Green" } else { "Red" })
    
    if ($result.BuildTime -gt 0) {
        Write-Host "  Build Time: $([math]::Round($result.BuildTime, 2))s" -ForegroundColor Gray
    }
    
    if ($result.Errors.Count -gt 0) {
        Write-Host "  Errors:" -ForegroundColor Red
        foreach ($error in $result.Errors) {
            Write-Host "    - $error" -ForegroundColor Red
        }
    }
    Write-Host ""
}

Write-Host "Total Architectures Tested: $totalArchTests" -ForegroundColor White
Write-Host "Architectures Passed: $passedArchTests" -ForegroundColor Green
Write-Host "Architectures Failed: $failedArchTests" -ForegroundColor $(if ($failedArchTests -eq 0) { "Green" } else { "Red" })
Write-Host ""

if ($failedArchTests -eq 0) {
    Write-Host "✓✓✓ ALL MULTI-ARCHITECTURE TESTS PASSED ✓✓✓" -ForegroundColor Green
    Write-Host ""
    Write-Host "Task 9 'Multi-Architecture Testing' completed successfully!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Requirements validated:" -ForegroundColor Gray
    Write-Host "  - 3.4 (Multi-architecture support)" -ForegroundColor Gray
    Write-Host "  - 12.5 (Multi-architecture testing)" -ForegroundColor Gray
    Write-Host ""
    Write-Host "Next steps:" -ForegroundColor Yellow
    Write-Host "  - Proceed to Task 10: CI/CD Integration" -ForegroundColor Gray
    Write-Host "  - Update GitHub Actions workflows for multi-arch builds" -ForegroundColor Gray
    Write-Host ""
    exit 0
} else {
    Write-Host "✗✗✗ SOME MULTI-ARCHITECTURE TESTS FAILED ✗✗✗" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please review the failed tests above and fix any issues." -ForegroundColor Red
    Write-Host ""
    exit 1
}
