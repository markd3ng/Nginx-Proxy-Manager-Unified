# Verify Alpine Build Success Script
# This script checks if the Alpine image was built successfully

param(
    [string]$ImageTag = "npm-unified:alpine-test"
)

$ErrorActionPreference = "Stop"

Write-Host "=== Verifying Alpine Build Success ===" -ForegroundColor Cyan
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
Write-Host "Checking image: $ImageTag" -ForegroundColor Yellow
Write-Host ""

# Check if image exists
$imageExists = docker images -q $ImageTag 2>$null
if (-not $imageExists) {
    Write-Host "✗ Image not found: $ImageTag" -ForegroundColor Red
    Write-Host "  Please build the image first using: .\scripts\build-alpine-test.ps1" -ForegroundColor Yellow
    exit 1
}

Write-Host "✓ Image exists: $ImageTag" -ForegroundColor Green

# Get image details
$imageInfo = docker images $ImageTag --format "{{.Repository}}:{{.Tag}} | Size: {{.Size}} | Created: {{.CreatedSince}}"
Write-Host "  $imageInfo" -ForegroundColor Gray

# Inspect image
Write-Host ""
Write-Host "Image Details:" -ForegroundColor Yellow

$imageInspect = docker inspect $ImageTag | ConvertFrom-Json
$imageSize = [math]::Round($imageInspect[0].Size / 1MB, 2)
$created = $imageInspect[0].Created
$architecture = $imageInspect[0].Architecture
$os = $imageInspect[0].Os

Write-Host "  Size:         $imageSize MB" -ForegroundColor White
Write-Host "  Created:      $created" -ForegroundColor White
Write-Host "  Architecture: $architecture" -ForegroundColor White
Write-Host "  OS:           $os" -ForegroundColor White

# Check build args
Write-Host ""
Write-Host "Build Configuration:" -ForegroundColor Yellow

$config = $imageInspect[0].Config
$env = $config.Env | Where-Object { $_ -match "NPM_BUILD_|NODE_ENV" }
foreach ($e in $env) {
    Write-Host "  $e" -ForegroundColor White
}

# Check exposed ports
Write-Host ""
Write-Host "Exposed Ports:" -ForegroundColor Yellow
$exposedPorts = $config.ExposedPorts.PSObject.Properties.Name
foreach ($port in $exposedPorts) {
    Write-Host "  $port" -ForegroundColor White
}

# Check volumes
Write-Host ""
Write-Host "Volumes:" -ForegroundColor Yellow
$volumes = $config.Volumes.PSObject.Properties.Name
foreach ($vol in $volumes) {
    Write-Host "  $vol" -ForegroundColor White
}

# Check entrypoint
Write-Host ""
Write-Host "Entrypoint:" -ForegroundColor Yellow
Write-Host "  $($config.Entrypoint -join ' ')" -ForegroundColor White

# Verify image layers
Write-Host ""
Write-Host "Image Layers:" -ForegroundColor Yellow
$history = docker history $ImageTag --no-trunc --format "{{.CreatedBy}}" | Select-Object -First 10
$layerCount = ($history | Measure-Object).Count
Write-Host "  Total layers: $layerCount" -ForegroundColor White

# Check for Alpine base
$alpineLayer = $history | Where-Object { $_ -match "alpine:3.19" }
if ($alpineLayer) {
    Write-Host "  ✓ Alpine 3.19 base detected" -ForegroundColor Green
} else {
    Write-Host "  ✗ Alpine 3.19 base not detected" -ForegroundColor Red
}

# Size comparison
Write-Host ""
Write-Host "Size Analysis:" -ForegroundColor Yellow

if ($imageSize -lt 500) {
    Write-Host "  ✓ Image size is optimal (<500 MB)" -ForegroundColor Green
} elseif ($imageSize -lt 700) {
    Write-Host "  ⚠ Image size is acceptable (500-700 MB)" -ForegroundColor Yellow
} else {
    Write-Host "  ✗ Image size is large (>700 MB)" -ForegroundColor Red
}

# Summary
Write-Host ""
Write-Host "=== Verification Summary ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "✓ Image built successfully" -ForegroundColor Green
Write-Host "✓ Image size: $imageSize MB" -ForegroundColor Green
Write-Host "✓ Architecture: $architecture" -ForegroundColor Green
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Yellow
Write-Host "  1. Run container: docker run -d -p 81:81 -p 80:80 -p 443:443 --name npm-test $ImageTag" -ForegroundColor White
Write-Host "  2. Check logs:    docker logs npm-test" -ForegroundColor White
Write-Host "  3. Test health:   curl http://localhost:81/api/health" -ForegroundColor White
Write-Host "  4. Stop:          docker stop npm-test && docker rm npm-test" -ForegroundColor White
Write-Host ""
