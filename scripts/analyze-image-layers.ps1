#!/usr/bin/env pwsh
# Script to analyze Docker image layers and identify optimization opportunities
# Task 6.2: 验证大小减少目标 - Analysis component

param(
    [Parameter(Mandatory=$true)]
    [string]$ImageTag,
    [int]$TopLayers = 20
)

Write-Host "=== Docker Image Layer Analysis ===" -ForegroundColor Cyan
Write-Host "Image: $ImageTag" -ForegroundColor White
Write-Host ""

# Check if Docker is available
try {
    docker --version | Out-Null
} catch {
    Write-Host "✗ Docker is not available. Please install Docker and try again." -ForegroundColor Red
    exit 1
}

# Check if image exists
$imageExists = docker images --format "{{.Repository}}:{{.Tag}}" | Select-String -Pattern "^$ImageTag$"
if (-not $imageExists) {
    Write-Host "✗ Image not found: $ImageTag" -ForegroundColor Red
    exit 1
}

Write-Host "✓ Image found" -ForegroundColor Green
Write-Host ""

# Show top layers by size
Write-Host "=== Top $TopLayers Largest Layers ===" -ForegroundColor Cyan
Write-Host ""
docker history $ImageTag --human --no-trunc | Select-Object -First ($TopLayers + 1)
Write-Host ""

# Analyze directory sizes
Write-Host "=== Directory Size Analysis ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Analyzing root directories..." -ForegroundColor Yellow

$dirSizes = docker run --rm $ImageTag sh -c "du -sh /* 2>/dev/null | sort -h" 2>$null
if ($dirSizes) {
    $dirSizes | ForEach-Object { Write-Host $_ }
} else {
    Write-Host "Unable to analyze directory sizes" -ForegroundColor Yellow
}
Write-Host ""

# Find large files
Write-Host "=== Large Files (> 10MB) ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Searching for large files..." -ForegroundColor Yellow

$largeFiles = docker run --rm $ImageTag sh -c "find / -type f -size +10M 2>/dev/null | xargs ls -lh 2>/dev/null" 2>$null
if ($largeFiles) {
    $largeFiles | ForEach-Object { Write-Host $_ }
} else {
    Write-Host "No files larger than 10MB found" -ForegroundColor Green
}
Write-Host ""

# Check for common bloat
Write-Host "=== Common Bloat Check ===" -ForegroundColor Cyan
Write-Host ""

$bloatChecks = @(
    @{
        Name = "APK Cache"
        Path = "/var/cache/apk/*"
        Description = "Alpine package manager cache"
    },
    @{
        Name = "Python Cache"
        Path = "/opt/certbot/**/__pycache__"
        Description = "Python bytecode cache"
    },
    @{
        Name = "Node Modules"
        Path = "/app/node_modules"
        Description = "Node.js dependencies"
    },
    @{
        Name = "Yarn Cache"
        Path = "/usr/local/share/.cache/yarn"
        Description = "Yarn package cache"
    },
    @{
        Name = "Temp Files"
        Path = "/tmp/*"
        Description = "Temporary files"
    },
    @{
        Name = "Log Files"
        Path = "/var/log/*"
        Description = "System logs"
    }
)

foreach ($check in $bloatChecks) {
    $size = docker run --rm $ImageTag sh -c "du -sh $($check.Path) 2>/dev/null | cut -f1" 2>$null
    if ($size -and $size -ne "0") {
        Write-Host "  $($check.Name): $size" -ForegroundColor Yellow
        Write-Host "    Path: $($check.Path)" -ForegroundColor Gray
        Write-Host "    Description: $($check.Description)" -ForegroundColor Gray
    } else {
        Write-Host "  $($check.Name): Not found or empty" -ForegroundColor Green
    }
}
Write-Host ""

# Check installed packages
Write-Host "=== Installed Packages ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Listing installed apk packages..." -ForegroundColor Yellow

$packages = docker run --rm $ImageTag apk list --installed 2>$null
if ($packages) {
    $packageCount = ($packages | Measure-Object).Count
    Write-Host "Total packages installed: $packageCount" -ForegroundColor White
    Write-Host ""
    Write-Host "Packages:" -ForegroundColor Gray
    $packages | ForEach-Object { Write-Host "  $_" -ForegroundColor Gray }
} else {
    Write-Host "Unable to list packages" -ForegroundColor Yellow
}
Write-Host ""

# Optimization recommendations
Write-Host "=== Optimization Recommendations ===" -ForegroundColor Cyan
Write-Host ""

Write-Host "1. Review installed packages and remove unnecessary ones" -ForegroundColor Yellow
Write-Host "2. Ensure all caches are cleaned in the Dockerfile" -ForegroundColor Yellow
Write-Host "3. Use multi-stage builds to exclude build dependencies" -ForegroundColor Yellow
Write-Host "4. Combine RUN commands to reduce layer count" -ForegroundColor Yellow
Write-Host "5. Remove development headers and tools from final image" -ForegroundColor Yellow
Write-Host ""

Write-Host "For detailed optimization, review the Dockerfile and:" -ForegroundColor White
Write-Host "  - Add 'rm -rf /var/cache/apk/*' after apk commands" -ForegroundColor Gray
Write-Host "  - Add 'find /opt/certbot -name __pycache__ -exec rm -rf {} +' for Python" -ForegroundColor Gray
Write-Host "  - Use '--no-cache' flag with apk add" -ForegroundColor Gray
Write-Host "  - Strip unnecessary files from copied artifacts" -ForegroundColor Gray
Write-Host ""
