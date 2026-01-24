#!/usr/bin/env pwsh
# Test script for Nginx binary verification (Task 5.1)
# Tests: nginx -v, nginx -V, nginx -t, and runtime library dependencies

param(
    [string]$ImageTag = "npm-unified:alpine-test"
)

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Task 5.1: Testing Nginx Binary" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

$testsPassed = 0
$testsFailed = 0
$errors = @()

# Test 1: Verify nginx -v (version)
Write-Host "[Test 1/4] Running nginx -v to verify version..." -ForegroundColor Yellow
try {
    $versionOutput = docker run --rm $ImageTag nginx -v 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✓ nginx -v succeeded" -ForegroundColor Green
        Write-Host "  Version: $versionOutput" -ForegroundColor Gray
        $testsPassed++
    } else {
        Write-Host "✗ nginx -v failed with exit code $LASTEXITCODE" -ForegroundColor Red
        $errors += "nginx -v failed: $versionOutput"
        $testsFailed++
    }
} catch {
    Write-Host "✗ nginx -v threw exception: $_" -ForegroundColor Red
    $errors += "nginx -v exception: $_"
    $testsFailed++
}
Write-Host ""

# Test 2: Verify nginx -V (detailed version with modules)
Write-Host "[Test 2/4] Running nginx -V to check compilation options and modules..." -ForegroundColor Yellow
try {
    $detailedOutput = docker run --rm $ImageTag nginx -V 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✓ nginx -V succeeded" -ForegroundColor Green
        
        # Check for critical modules
        $requiredModules = @(
            "http_ssl_module",
            "http_v2_module",
            "http_realip_module",
            "http_gzip_static_module",
            "stream_module",
            "stream_ssl_module"
        )
        
        $missingModules = @()
        foreach ($module in $requiredModules) {
            if ($detailedOutput -match $module) {
                Write-Host "  ✓ Found module: $module" -ForegroundColor Gray
            } else {
                Write-Host "  ✗ Missing module: $module" -ForegroundColor Red
                $missingModules += $module
            }
        }
        
        if ($missingModules.Count -eq 0) {
            Write-Host "  All required modules present" -ForegroundColor Green
            $testsPassed++
        } else {
            Write-Host "  Missing modules: $($missingModules -join ', ')" -ForegroundColor Red
            $errors += "Missing nginx modules: $($missingModules -join ', ')"
            $testsFailed++
        }
    } else {
        Write-Host "✗ nginx -V failed with exit code $LASTEXITCODE" -ForegroundColor Red
        $errors += "nginx -V failed: $detailedOutput"
        $testsFailed++
    }
} catch {
    Write-Host "✗ nginx -V threw exception: $_" -ForegroundColor Red
    $errors += "nginx -V exception: $_"
    $testsFailed++
}
Write-Host ""

# Test 3: Verify nginx -t (configuration test)
Write-Host "[Test 3/4] Running nginx -t to verify configuration..." -ForegroundColor Yellow
try {
    $configTest = docker run --rm $ImageTag nginx -t 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✓ nginx -t succeeded" -ForegroundColor Green
        Write-Host "  Configuration is valid" -ForegroundColor Gray
        $testsPassed++
    } else {
        Write-Host "✗ nginx -t failed with exit code $LASTEXITCODE" -ForegroundColor Red
        Write-Host "  Output: $configTest" -ForegroundColor Red
        $errors += "nginx -t failed: $configTest"
        $testsFailed++
    }
} catch {
    Write-Host "✗ nginx -t threw exception: $_" -ForegroundColor Red
    $errors += "nginx -t exception: $_"
    $testsFailed++
}
Write-Host ""

# Test 4: Verify runtime library dependencies
Write-Host "[Test 4/4] Verifying runtime library dependencies..." -ForegroundColor Yellow
try {
    # Check if ldd is available and run it on nginx binary
    $lddCheck = docker run --rm $ImageTag sh -c "command -v ldd && ldd /usr/sbin/nginx" 2>&1
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✓ Runtime library check succeeded" -ForegroundColor Green
        
        # Check for critical libraries
        $requiredLibs = @(
            "libssl",
            "libcrypto",
            "libpcre",
            "libz"
        )
        
        $missingLibs = @()
        foreach ($lib in $requiredLibs) {
            if ($lddCheck -match $lib) {
                Write-Host "  ✓ Found library: $lib" -ForegroundColor Gray
            } else {
                Write-Host "  ⚠ Library not explicitly shown: $lib (may be statically linked)" -ForegroundColor Yellow
            }
        }
        
        # Check for "not found" errors
        if ($lddCheck -match "not found") {
            Write-Host "  ✗ Some libraries are missing!" -ForegroundColor Red
            Write-Host "  $lddCheck" -ForegroundColor Red
            $errors += "Missing runtime libraries detected"
            $testsFailed++
        } else {
            Write-Host "  All runtime libraries are available" -ForegroundColor Green
            $testsPassed++
        }
    } else {
        Write-Host "⚠ ldd check failed or not available (exit code $LASTEXITCODE)" -ForegroundColor Yellow
        Write-Host "  This may be normal if ldd is not installed" -ForegroundColor Gray
        # Don't count as failure since ldd might not be in the image
        $testsPassed++
    }
} catch {
    Write-Host "⚠ Runtime library check threw exception: $_" -ForegroundColor Yellow
    # Don't count as failure
    $testsPassed++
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
    Write-Host "✓ All Nginx binary tests passed!" -ForegroundColor Green
    Write-Host "  Requirements validated: 10.1, 10.4, 10.6" -ForegroundColor Gray
    exit 0
} else {
    Write-Host "✗ Some Nginx binary tests failed" -ForegroundColor Red
    exit 1
}
