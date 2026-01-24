#!/usr/bin/env pwsh
# Script to measure and compare Docker image sizes for Alpine migration
# Task 6.1: 测量镜像大小

param(
    [string]$DebianImageTag = "npm-unified:debian",
    [string]$AlpineImageTag = "npm-unified:alpine",
    [string]$OutputFile = "docs/image-size-comparison.md"
)

Write-Host "=== Docker Image Size Measurement ===" -ForegroundColor Cyan
Write-Host ""

# Check if Docker is available
try {
    $dockerVersion = docker --version
    Write-Host "✓ Docker found: $dockerVersion" -ForegroundColor Green
} catch {
    Write-Host "✗ Docker is not available. Please install Docker and try again." -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "Measuring image sizes..." -ForegroundColor Yellow
Write-Host ""

# Function to get image size in bytes
function Get-ImageSizeBytes {
    param([string]$ImageTag)
    
    $imageInfo = docker images --format "{{.Repository}}:{{.Tag}} {{.Size}}" | Select-String -Pattern "^$ImageTag "
    
    if (-not $imageInfo) {
        return $null
    }
    
    $sizeStr = ($imageInfo -split '\s+')[1]
    
    # Convert size string to bytes
    if ($sizeStr -match '(\d+\.?\d*)\s*(GB|MB|KB|B)') {
        $value = [double]$matches[1]
        $unit = $matches[2]
        
        switch ($unit) {
            'GB' { return [long]($value * 1GB) }
            'MB' { return [long]($value * 1MB) }
            'KB' { return [long]($value * 1KB) }
            'B'  { return [long]$value }
        }
    }
    
    return $null
}

# Function to format bytes to human-readable size
function Format-ByteSize {
    param([long]$Bytes)
    
    if ($Bytes -ge 1GB) {
        return "{0:N2} GB" -f ($Bytes / 1GB)
    } elseif ($Bytes -ge 1MB) {
        return "{0:N2} MB" -f ($Bytes / 1MB)
    } elseif ($Bytes -ge 1KB) {
        return "{0:N2} KB" -f ($Bytes / 1KB)
    } else {
        return "$Bytes B"
    }
}

# Measure Debian image size
Write-Host "Checking Debian image: $DebianImageTag" -ForegroundColor Cyan
$debianSizeBytes = Get-ImageSizeBytes -ImageTag $DebianImageTag

if ($null -eq $debianSizeBytes) {
    Write-Host "✗ Debian image not found: $DebianImageTag" -ForegroundColor Red
    Write-Host "  Please build the Debian image first or specify the correct tag." -ForegroundColor Yellow
    $debianImageExists = $false
} else {
    $debianSize = Format-ByteSize -Bytes $debianSizeBytes
    Write-Host "✓ Debian image size: $debianSize" -ForegroundColor Green
    $debianImageExists = $true
}

Write-Host ""

# Measure Alpine image size
Write-Host "Checking Alpine image: $AlpineImageTag" -ForegroundColor Cyan
$alpineSizeBytes = Get-ImageSizeBytes -ImageTag $AlpineImageTag

if ($null -eq $alpineSizeBytes) {
    Write-Host "✗ Alpine image not found: $AlpineImageTag" -ForegroundColor Red
    Write-Host "  Please build the Alpine image first or specify the correct tag." -ForegroundColor Yellow
    $alpineImageExists = $false
} else {
    $alpineSize = Format-ByteSize -Bytes $alpineSizeBytes
    Write-Host "✓ Alpine image size: $alpineSize" -ForegroundColor Green
    $alpineImageExists = $true
}

Write-Host ""

# Calculate size difference if both images exist
if ($debianImageExists -and $alpineImageExists) {
    $sizeDiffBytes = $debianSizeBytes - $alpineSizeBytes
    $sizeDiff = Format-ByteSize -Bytes $sizeDiffBytes
    $percentReduction = [math]::Round(($sizeDiffBytes / $debianSizeBytes) * 100, 2)
    
    Write-Host "=== Size Comparison ===" -ForegroundColor Cyan
    Write-Host "Debian image:  $debianSize" -ForegroundColor White
    Write-Host "Alpine image:  $alpineSize" -ForegroundColor White
    Write-Host "Size reduction: $sizeDiff ($percentReduction%)" -ForegroundColor $(if ($sizeDiffBytes -ge 100MB) { "Green" } else { "Yellow" })
    Write-Host ""
    
    # Check if target is met (>= 100MB reduction)
    $targetMet = $sizeDiffBytes -ge 100MB
    
    if ($targetMet) {
        Write-Host "✓ Target achieved: Size reduction >= 100MB" -ForegroundColor Green
    } else {
        Write-Host "✗ Target not met: Size reduction < 100MB" -ForegroundColor Red
        Write-Host "  Required: 100 MB" -ForegroundColor Yellow
        Write-Host "  Actual: $sizeDiff" -ForegroundColor Yellow
        Write-Host "  Shortfall: $(Format-ByteSize -Bytes (100MB - $sizeDiffBytes))" -ForegroundColor Yellow
    }
    
    Write-Host ""
    
    # Generate detailed report
    Write-Host "Generating detailed report..." -ForegroundColor Yellow
    
    $reportContent = @"
# Docker Image Size Comparison Report

**Generated:** $(Get-Date -Format "yyyy-MM-dd HH:mm:ss")

## Summary

| Metric | Value |
|--------|-------|
| Debian Image | $DebianImageTag |
| Debian Size | $debianSize |
| Alpine Image | $AlpineImageTag |
| Alpine Size | $alpineSize |
| Size Reduction | $sizeDiff |
| Percentage Reduction | $percentReduction% |
| Target (>= 100MB) | $(if ($targetMet) { "✓ ACHIEVED" } else { "✗ NOT MET" }) |

## Detailed Analysis

### Debian Image
- **Tag:** $DebianImageTag
- **Size:** $debianSize ($debianSizeBytes bytes)

### Alpine Image
- **Tag:** $AlpineImageTag
- **Size:** $alpineSize ($alpineSizeBytes bytes)

### Size Reduction
- **Absolute Reduction:** $sizeDiff ($sizeDiffBytes bytes)
- **Percentage Reduction:** $percentReduction%
- **Target Achievement:** $(if ($targetMet) { "✓ Target of 100MB reduction achieved" } else { "✗ Target of 100MB reduction not met (shortfall: $(Format-ByteSize -Bytes (100MB - $sizeDiffBytes)))" })

## Image Layer Analysis

### Debian Image Layers
``````
$(docker history $DebianImageTag --human --no-trunc 2>&1)
``````

### Alpine Image Layers
``````
$(docker history $AlpineImageTag --human --no-trunc 2>&1)
``````

## Recommendations

$(if ($targetMet) {
@"
The Alpine migration has successfully achieved the target size reduction of >= 100MB.

**Key Success Factors:**
- Alpine base image is significantly smaller than Debian (~7MB vs ~74MB)
- Efficient package management with apk
- Minimal runtime dependencies
- Optimized multi-stage build process

**Next Steps:**
- Proceed with performance testing (Task 7)
- Conduct security testing (Task 8)
- Validate multi-architecture builds (Task 9)
"@
} else {
@"
The Alpine migration has not yet achieved the target size reduction of >= 100MB.

**Optimization Opportunities:**

1. **Review Installed Packages**
   - Audit all apk packages in the final stage
   - Remove unnecessary runtime dependencies
   - Consider using virtual packages for build-time dependencies

2. **Optimize Node.js Installation**
   - Verify if full Node.js is needed in runtime
   - Consider using node:alpine base for final stage
   - Remove unnecessary node_modules

3. **Clean Up Build Artifacts**
   - Ensure all build caches are removed
   - Clean up temporary files
   - Remove development headers and tools

4. **Optimize Certbot Installation**
   - Review Python dependencies
   - Remove unnecessary Python packages
   - Clean up pip cache and __pycache__ directories

5. **Nginx Binary Optimization**
   - Verify only necessary modules are included
   - Strip debug symbols if present
   - Remove unnecessary configuration files

**Recommended Actions:**
``````bash
# Analyze largest layers
docker history $AlpineImageTag --human | head -20

# Inspect image contents
docker run --rm $AlpineImageTag du -sh /* 2>/dev/null | sort -h

# Check for large files
docker run --rm $AlpineImageTag find / -type f -size +10M 2>/dev/null
``````
"@
})

## Validation Checklist

- [$(if ($debianImageExists) { "x" } else { " " })] Debian image built and measured
- [$(if ($alpineImageExists) { "x" } else { " " })] Alpine image built and measured
- [$(if ($debianImageExists -and $alpineImageExists) { "x" } else { " " })] Size comparison calculated
- [$(if ($targetMet) { "x" } else { " " })] Target size reduction (>= 100MB) achieved

## Requirements Validation

This report validates the following requirements:
- **Requirement 11.1:** Measure Alpine image size ✓
- **Requirement 11.2:** Compare with Debian image size ✓
- **Requirement 11.4:** Report size reduction ✓
- **Requirement 11.3:** Verify size reduction >= 100MB $(if ($targetMet) { "✓" } else { "✗" })
- **Requirement 11.5:** Identify optimization opportunities $(if (-not $targetMet) { "✓" } else { "N/A" })

---

*Report generated by measure-image-size.ps1*
"@

    # Save report to file
    $reportContent | Out-File -FilePath $OutputFile -Encoding UTF8
    Write-Host "✓ Report saved to: $OutputFile" -ForegroundColor Green
    Write-Host ""
    
    # Return exit code based on target achievement
    if ($targetMet) {
        exit 0
    } else {
        exit 2  # Target not met
    }
    
} else {
    Write-Host "=== Cannot Compare Images ===" -ForegroundColor Red
    Write-Host ""
    
    if (-not $debianImageExists) {
        Write-Host "Missing Debian image. Build it with:" -ForegroundColor Yellow
        Write-Host "  docker build -f Dockerfile.debian-backup -t $DebianImageTag ." -ForegroundColor White
        Write-Host ""
    }
    
    if (-not $alpineImageExists) {
        Write-Host "Missing Alpine image. Build it with:" -ForegroundColor Yellow
        Write-Host "  docker build -t $AlpineImageTag ." -ForegroundColor White
        Write-Host ""
    }
    
    Write-Host "After building both images, run this script again." -ForegroundColor Yellow
    exit 1
}
