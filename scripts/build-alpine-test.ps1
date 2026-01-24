# Build Alpine Test Script
# This script builds the Alpine-based Docker image for testing

param(
    [string]$Tag = "npm-unified:alpine-test",
    [switch]$NoBuildCache = $false
)

$ErrorActionPreference = "Stop"

Write-Host "=== Building Alpine-based NPM Unified Image ===" -ForegroundColor Cyan
Write-Host ""

# Configuration
$NGINX_VERSION = "1.29.4"
$BUILD_NUMBER = "20"
$NGINX_ENCODED_TAG = "nginx-mainline-mk%2F$NGINX_VERSION-$BUILD_NUMBER"
$NPM_VERSION = "v2.13.6"
$BUILD_VERSION = "2.13.6"
$BUILD_COMMIT = (git rev-parse HEAD 2>$null) ?? "local-build"
$BUILD_DATE = Get-Date -Format "yyyy-MM-ddTHH:mm:ssZ"

Write-Host "Build Configuration:" -ForegroundColor Yellow
Write-Host "  Nginx Version:    $NGINX_VERSION-$BUILD_NUMBER" -ForegroundColor White
Write-Host "  NPM Version:      $NPM_VERSION" -ForegroundColor White
Write-Host "  Build Version:    $BUILD_VERSION" -ForegroundColor White
Write-Host "  Image Tag:        $Tag" -ForegroundColor White
Write-Host "  Build Commit:     $BUILD_COMMIT" -ForegroundColor White
Write-Host "  Build Date:       $BUILD_DATE" -ForegroundColor White
Write-Host ""

# Build arguments
$buildArgs = @(
    "--build-arg", "NGINX_VERSION=$NGINX_VERSION",
    "--build-arg", "BUILD_NUMBER=$BUILD_NUMBER",
    "--build-arg", "NGINX_ENCODED_TAG=$NGINX_ENCODED_TAG",
    "--build-arg", "NPM_VERSION=$NPM_VERSION",
    "--build-arg", "BUILD_VERSION=$BUILD_VERSION",
    "--build-arg", "BUILD_COMMIT=$BUILD_COMMIT",
    "--build-arg", "BUILD_DATE=$BUILD_DATE",
    "--tag", $Tag
)

if ($NoBuildCache) {
    $buildArgs += "--no-cache"
    Write-Host "Building with --no-cache flag" -ForegroundColor Yellow
}

# Change to project root
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$projectRoot = Split-Path -Parent $scriptDir
Set-Location $projectRoot

Write-Host "Starting Docker build..." -ForegroundColor Cyan
Write-Host "Working directory: $projectRoot" -ForegroundColor Gray
Write-Host ""

# Build the image
$buildCommand = "docker build $($buildArgs -join ' ') ."
Write-Host "Command: $buildCommand" -ForegroundColor Gray
Write-Host ""

try {
    & docker build @buildArgs .
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host ""
        Write-Host "=== Build Successful ===" -ForegroundColor Green
        Write-Host ""
        Write-Host "Image built: $Tag" -ForegroundColor Green
        Write-Host ""
        Write-Host "Next steps:" -ForegroundColor Yellow
        Write-Host "  1. Run container: docker run -d -p 81:81 -p 80:80 -p 443:443 $Tag" -ForegroundColor White
        Write-Host "  2. Check logs:    docker logs <container-id>" -ForegroundColor White
        Write-Host "  3. Test health:   curl http://localhost:81/api/health" -ForegroundColor White
        Write-Host ""
    } else {
        Write-Host ""
        Write-Host "=== Build Failed ===" -ForegroundColor Red
        Write-Host "Exit code: $LASTEXITCODE" -ForegroundColor Red
        exit $LASTEXITCODE
    }
} catch {
    Write-Host ""
    Write-Host "=== Build Error ===" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}
