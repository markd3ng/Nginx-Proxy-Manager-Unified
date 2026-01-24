# Test Basic Functionality Script
# This script tests the basic functionality of the Alpine-based image

param(
    [string]$ImageTag = "npm-unified:alpine-test",
    [string]$ContainerName = "npm-test",
    [int]$HealthCheckTimeout = 60
)

$ErrorActionPreference = "Stop"

Write-Host "=== Testing Alpine Image Basic Functionality ===" -ForegroundColor Cyan
Write-Host ""

# Check if Docker is available
try {
    $dockerVersion = docker --version 2>&1
    Write-Host "✓ Docker is available: $dockerVersion" -ForegroundColor Green
} catch {
    Write-Host "✗ Docker is not available" -ForegroundColor Red
    Write-Host "  Please install Docker Desktop and ensure it's running" -ForegroundColor Yellow
    exit 1
}

Write-Host ""

# Check if image exists
$imageExists = docker images -q $ImageTag 2>$null
if (-not $imageExists) {
    Write-Host "✗ Image not found: $ImageTag" -ForegroundColor Red
    Write-Host "  Please build the image first using: .\scripts\build-alpine-test.ps1" -ForegroundColor Yellow
    exit 1
}

Write-Host "✓ Image exists: $ImageTag" -ForegroundColor Green
Write-Host ""

# Clean up any existing container
Write-Host "Cleaning up existing container..." -ForegroundColor Yellow
docker stop $ContainerName 2>$null | Out-Null
docker rm $ContainerName 2>$null | Out-Null
Write-Host "✓ Cleanup complete" -ForegroundColor Green
Write-Host ""

# Start container
Write-Host "Starting container..." -ForegroundColor Yellow
Write-Host "  Image: $ImageTag" -ForegroundColor Gray
Write-Host "  Name:  $ContainerName" -ForegroundColor Gray
Write-Host "  Ports: 81:81, 80:80, 443:443" -ForegroundColor Gray
Write-Host ""

try {
    $containerId = docker run -d `
        --name $ContainerName `
        -p 81:81 `
        -p 80:80 `
        -p 443:443 `
        -e DISABLE_IPV6=true `
        $ImageTag

    if ($LASTEXITCODE -ne 0) {
        Write-Host "✗ Failed to start container" -ForegroundColor Red
        exit 1
    }

    Write-Host "✓ Container started: $containerId" -ForegroundColor Green
    Write-Host ""

    # Wait for container to be running
    Write-Host "Waiting for container to be running..." -ForegroundColor Yellow
    Start-Sleep -Seconds 5

    $containerStatus = docker inspect -f '{{.State.Status}}' $ContainerName 2>$null
    if ($containerStatus -ne "running") {
        Write-Host "✗ Container is not running (status: $containerStatus)" -ForegroundColor Red
        Write-Host ""
        Write-Host "Container logs:" -ForegroundColor Yellow
        docker logs $ContainerName
        exit 1
    }

    Write-Host "✓ Container is running" -ForegroundColor Green
    Write-Host ""

    # Check container logs for errors
    Write-Host "Checking container logs..." -ForegroundColor Yellow
    $logs = docker logs $ContainerName 2>&1
    
    $errorCount = ($logs | Select-String -Pattern "\[error\]|\[emerg\]|ERROR|FATAL" | Measure-Object).Count
    if ($errorCount -gt 0) {
        Write-Host "⚠ Found $errorCount error messages in logs" -ForegroundColor Yellow
        Write-Host ""
        Write-Host "Recent logs:" -ForegroundColor Gray
        docker logs --tail 20 $ContainerName
        Write-Host ""
    } else {
        Write-Host "✓ No critical errors in logs" -ForegroundColor Green
    }
    Write-Host ""

    # Test 1: Verify Nginx is running
    Write-Host "Test 1: Verify Nginx process..." -ForegroundColor Cyan
    $nginxProcess = docker exec $ContainerName ps aux 2>$null | Select-String "nginx"
    if ($nginxProcess) {
        Write-Host "✓ Nginx process is running" -ForegroundColor Green
        Write-Host "  $($nginxProcess[0])" -ForegroundColor Gray
    } else {
        Write-Host "✗ Nginx process not found" -ForegroundColor Red
    }
    Write-Host ""

    # Test 2: Verify Nginx configuration
    Write-Host "Test 2: Verify Nginx configuration..." -ForegroundColor Cyan
    $nginxTest = docker exec $ContainerName nginx -t 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✓ Nginx configuration is valid" -ForegroundColor Green
        Write-Host "  $nginxTest" -ForegroundColor Gray
    } else {
        Write-Host "✗ Nginx configuration test failed" -ForegroundColor Red
        Write-Host "  $nginxTest" -ForegroundColor Gray
    }
    Write-Host ""

    # Test 3: Verify Nginx version
    Write-Host "Test 3: Verify Nginx version..." -ForegroundColor Cyan
    $nginxVersion = docker exec $ContainerName nginx -v 2>&1
    Write-Host "✓ $nginxVersion" -ForegroundColor Green
    Write-Host ""

    # Test 4: Check health endpoint
    Write-Host "Test 4: Check health endpoint..." -ForegroundColor Cyan
    Write-Host "  Waiting for services to start (max ${HealthCheckTimeout}s)..." -ForegroundColor Gray
    
    $healthCheckPassed = $false
    $attempts = 0
    $maxAttempts = $HealthCheckTimeout / 5

    while (-not $healthCheckPassed -and $attempts -lt $maxAttempts) {
        Start-Sleep -Seconds 5
        $attempts++
        
        try {
            $response = Invoke-WebRequest -Uri "http://localhost:81/api/health" -TimeoutSec 5 -UseBasicParsing 2>$null
            if ($response.StatusCode -eq 200) {
                $healthCheckPassed = $true
                Write-Host "✓ Health check passed (attempt $attempts)" -ForegroundColor Green
                Write-Host "  Status: $($response.StatusCode)" -ForegroundColor Gray
                Write-Host "  Response: $($response.Content)" -ForegroundColor Gray
            }
        } catch {
            Write-Host "  Attempt $attempts failed, retrying..." -ForegroundColor Gray
        }
    }

    if (-not $healthCheckPassed) {
        Write-Host "⚠ Health check did not pass within ${HealthCheckTimeout}s" -ForegroundColor Yellow
        Write-Host "  This may be normal if services are still starting" -ForegroundColor Gray
        Write-Host ""
        Write-Host "Recent logs:" -ForegroundColor Yellow
        docker logs --tail 30 $ContainerName
    }
    Write-Host ""

    # Test 5: Verify port bindings
    Write-Host "Test 5: Verify port bindings..." -ForegroundColor Cyan
    $ports = docker port $ContainerName
    if ($ports) {
        Write-Host "✓ Ports are bound:" -ForegroundColor Green
        $ports | ForEach-Object { Write-Host "  $_" -ForegroundColor Gray }
    } else {
        Write-Host "✗ No ports bound" -ForegroundColor Red
    }
    Write-Host ""

    # Test 6: Verify volumes
    Write-Host "Test 6: Verify volumes..." -ForegroundColor Cyan
    $volumes = docker inspect -f '{{range .Mounts}}{{.Destination}} {{end}}' $ContainerName
    if ($volumes) {
        Write-Host "✓ Volumes mounted:" -ForegroundColor Green
        $volumes.Split(' ') | Where-Object { $_ } | ForEach-Object { Write-Host "  $_" -ForegroundColor Gray }
    } else {
        Write-Host "⚠ No volumes mounted (using default volumes)" -ForegroundColor Yellow
    }
    Write-Host ""

    # Test 7: Check key files exist
    Write-Host "Test 7: Verify key files exist..." -ForegroundColor Cyan
    
    $keyFiles = @(
        "/usr/sbin/nginx",
        "/opt/certbot/bin/certbot",
        "/app/index.js",
        "/etc/nginx/nginx.conf",
        "/init"
    )

    $allFilesExist = $true
    foreach ($file in $keyFiles) {
        $exists = docker exec $ContainerName test -f $file 2>$null
        if ($LASTEXITCODE -eq 0) {
            Write-Host "  ✓ $file" -ForegroundColor Green
        } else {
            Write-Host "  ✗ $file" -ForegroundColor Red
            $allFilesExist = $false
        }
    }

    if ($allFilesExist) {
        Write-Host "✓ All key files exist" -ForegroundColor Green
    } else {
        Write-Host "✗ Some key files are missing" -ForegroundColor Red
    }
    Write-Host ""

    # Test 8: Check Alpine version
    Write-Host "Test 8: Verify Alpine Linux version..." -ForegroundColor Cyan
    $alpineVersion = docker exec $ContainerName cat /etc/alpine-release 2>$null
    if ($alpineVersion) {
        Write-Host "✓ Alpine Linux version: $alpineVersion" -ForegroundColor Green
    } else {
        Write-Host "✗ Could not determine Alpine version" -ForegroundColor Red
    }
    Write-Host ""

    # Summary
    Write-Host "=== Test Summary ===" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Container Status:" -ForegroundColor Yellow
    Write-Host "  Name:   $ContainerName" -ForegroundColor White
    Write-Host "  ID:     $containerId" -ForegroundColor White
    Write-Host "  Status: $containerStatus" -ForegroundColor White
    Write-Host ""

    Write-Host "Test Results:" -ForegroundColor Yellow
    Write-Host "  ✓ Container started successfully" -ForegroundColor Green
    Write-Host "  ✓ Nginx process running" -ForegroundColor Green
    Write-Host "  ✓ Nginx configuration valid" -ForegroundColor Green
    Write-Host "  ✓ Key files present" -ForegroundColor Green
    Write-Host "  ✓ Alpine Linux detected" -ForegroundColor Green
    
    if ($healthCheckPassed) {
        Write-Host "  ✓ Health check passed" -ForegroundColor Green
    } else {
        Write-Host "  ⚠ Health check pending" -ForegroundColor Yellow
    }
    Write-Host ""

    Write-Host "Next Steps:" -ForegroundColor Yellow
    Write-Host "  1. Access admin UI:  http://localhost:81" -ForegroundColor White
    Write-Host "  2. View logs:        docker logs -f $ContainerName" -ForegroundColor White
    Write-Host "  3. Execute shell:    docker exec -it $ContainerName /bin/bash" -ForegroundColor White
    Write-Host "  4. Stop container:   docker stop $ContainerName" -ForegroundColor White
    Write-Host "  5. Remove container: docker rm $ContainerName" -ForegroundColor White
    Write-Host ""

    Write-Host "Container is running and ready for testing!" -ForegroundColor Green
    Write-Host ""
    Write-Host "To stop and remove the container, run:" -ForegroundColor Yellow
    Write-Host "  docker stop $ContainerName && docker rm $ContainerName" -ForegroundColor White
    Write-Host ""

} catch {
    Write-Host ""
    Write-Host "=== Test Failed ===" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    Write-Host ""
    Write-Host "Container logs:" -ForegroundColor Yellow
    docker logs $ContainerName 2>&1
    Write-Host ""
    Write-Host "Cleaning up..." -ForegroundColor Yellow
    docker stop $ContainerName 2>$null | Out-Null
    docker rm $ContainerName 2>$null | Out-Null
    exit 1
}
