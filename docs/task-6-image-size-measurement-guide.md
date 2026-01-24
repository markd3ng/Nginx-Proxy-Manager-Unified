# Task 6: Image Size Measurement and Verification Guide

**Task:** 测量和验证镜像大小  
**Status:** Implementation Complete  
**Date:** 2026-01-24

## Overview

This guide provides instructions for measuring and comparing Docker image sizes between the Debian and Alpine versions of Nginx Proxy Manager Unified, and verifying that the migration achieves the target size reduction of >= 100MB.

## Prerequisites

1. **Docker installed and running**
2. **Both images built:**
   - Debian image: `npm-unified:debian`
   - Alpine image: `npm-unified:alpine`

## Building the Images

If you haven't built the images yet, follow these steps:

### Build Debian Image (Baseline)

```powershell
# Build from the backup Dockerfile
docker build -f Dockerfile.debian-backup -t npm-unified:debian .
```

### Build Alpine Image (Migration Target)

```powershell
# Build from the current Dockerfile
docker build -t npm-unified:alpine .
```

## Task 6.1: Measure Image Sizes

### Automated Measurement

Run the comprehensive measurement script:

```powershell
# Run with default tags
.\scripts\measure-image-size.ps1

# Or specify custom tags
.\scripts\measure-image-size.ps1 -DebianImageTag "npm-unified:debian" -AlpineImageTag "npm-unified:alpine"

# Specify custom output file
.\scripts\measure-image-size.ps1 -OutputFile "docs/my-size-report.md"
```

### Manual Measurement

If you prefer to measure manually:

```powershell
# List all images with sizes
docker images

# Get specific image sizes
docker images npm-unified:debian --format "{{.Repository}}:{{.Tag}} - {{.Size}}"
docker images npm-unified:alpine --format "{{.Repository}}:{{.Tag}} - {{.Size}}"

# Get detailed layer information
docker history npm-unified:debian --human
docker history npm-unified:alpine --human
```

### Expected Output

The script will:
1. ✓ Detect Docker availability
2. ✓ Measure Debian image size
3. ✓ Measure Alpine image size
4. ✓ Calculate size difference
5. ✓ Calculate percentage reduction
6. ✓ Verify target achievement (>= 100MB)
7. ✓ Generate detailed report

### Output Files

- **Report:** `docs/image-size-comparison.md`
  - Detailed size comparison
  - Layer analysis
  - Optimization recommendations
  - Requirements validation

## Task 6.2: Verify Size Reduction Target

### Target Criteria

**Requirement 11.3:** Size reduction MUST be >= 100MB

### Verification Process

The measurement script automatically verifies the target:

```powershell
# Run measurement (exit code indicates success)
.\scripts\measure-image-size.ps1

# Check exit code
if ($LASTEXITCODE -eq 0) {
    Write-Host "✓ Target achieved: Size reduction >= 100MB"
} elseif ($LASTEXITCODE -eq 2) {
    Write-Host "✗ Target not met: Size reduction < 100MB"
} else {
    Write-Host "✗ Error: Unable to measure images"
}
```

### If Target Not Met

If the size reduction is less than 100MB, use the analysis script:

```powershell
# Analyze Alpine image layers
.\scripts\analyze-image-layers.ps1 -ImageTag "npm-unified:alpine"

# Analyze top 30 layers
.\scripts\analyze-image-layers.ps1 -ImageTag "npm-unified:alpine" -TopLayers 30
```

The analysis script will identify:
- Largest layers in the image
- Directory sizes
- Large files (> 10MB)
- Common bloat (caches, temp files)
- Installed packages
- Optimization opportunities

### Common Optimization Strategies

If the target is not met, consider these optimizations:

#### 1. Package Cleanup

```dockerfile
# Ensure apk cache is cleaned
RUN apk add --no-cache package1 package2 \
    && rm -rf /var/cache/apk/*
```

#### 2. Python Cache Cleanup

```dockerfile
# Remove Python bytecode cache
RUN find /opt/certbot -type d -name '__pycache__' -exec rm -rf {} + \
    && find /opt/certbot -type f -name '*.pyc' -delete
```

#### 3. Node Modules Optimization

```dockerfile
# Install only production dependencies
RUN yarn install --production --frozen-lockfile \
    && yarn cache clean
```

#### 4. Combine RUN Commands

```dockerfile
# Bad: Multiple layers
RUN apk add package1
RUN apk add package2
RUN rm -rf /tmp/*

# Good: Single layer
RUN apk add --no-cache package1 package2 \
    && rm -rf /tmp/*
```

#### 5. Multi-Stage Build Optimization

```dockerfile
# Only copy necessary artifacts from build stages
COPY --from=builder /app/dist /app/dist
# Don't copy entire /app directory
```

## Expected Results

### Baseline Expectations

Based on the Alpine migration design:

| Metric | Expected Value |
|--------|----------------|
| Debian Base Image | ~74 MB |
| Alpine Base Image | ~7 MB |
| Base Image Savings | ~67 MB |
| Total Target Reduction | >= 100 MB |
| Expected Final Alpine Size | < (Debian Size - 100 MB) |

### Success Criteria

- ✓ Debian image size measured
- ✓ Alpine image size measured
- ✓ Size difference calculated
- ✓ Size reduction >= 100 MB
- ✓ Detailed report generated
- ✓ Requirements 11.1, 11.2, 11.3, 11.4 validated

## Troubleshooting

### Docker Not Available

**Error:** `Docker is not available`

**Solution:**
1. Install Docker Desktop for Windows
2. Start Docker Desktop
3. Verify: `docker --version`

### Image Not Found

**Error:** `Image not found: npm-unified:debian`

**Solution:**
1. Build the missing image (see "Building the Images" section)
2. Verify image exists: `docker images | Select-String npm-unified`

### Size Measurement Fails

**Error:** Unable to parse image size

**Solution:**
1. Check Docker output format: `docker images --format "{{.Size}}"`
2. Ensure Docker is up to date
3. Try manual measurement

### Report Generation Fails

**Error:** Cannot write to output file

**Solution:**
1. Check file permissions
2. Ensure `docs/` directory exists
3. Specify alternative output path

## Requirements Validation

This task validates the following requirements from `requirements.md`:

### Requirement 11.1: Measure Alpine Image Size
- ✓ Script measures Alpine image size in bytes
- ✓ Converts to human-readable format
- ✓ Records in report

### Requirement 11.2: Compare with Debian Image Size
- ✓ Script measures Debian image size
- ✓ Calculates absolute difference
- ✓ Calculates percentage reduction

### Requirement 11.3: Verify Size Reduction >= 100MB
- ✓ Script validates target achievement
- ✓ Reports success/failure clearly
- ✓ Returns appropriate exit code

### Requirement 11.4: Report Size Reduction
- ✓ Generates comprehensive markdown report
- ✓ Includes size comparison table
- ✓ Includes layer analysis
- ✓ Includes recommendations

### Requirement 11.5: Identify Optimization Opportunities
- ✓ Analysis script identifies bloat
- ✓ Provides specific recommendations
- ✓ Lists optimization strategies

## Next Steps

After completing Task 6:

1. **If target achieved (>= 100MB reduction):**
   - ✓ Mark Task 6 as complete
   - → Proceed to Task 7: Performance Testing
   - → Continue with Task 8: Security Testing

2. **If target not met (< 100MB reduction):**
   - Run analysis script
   - Review optimization recommendations
   - Implement optimizations in Dockerfile
   - Rebuild Alpine image
   - Re-run measurement
   - Repeat until target achieved

## Scripts Reference

### measure-image-size.ps1

**Purpose:** Measure and compare image sizes

**Parameters:**
- `-DebianImageTag`: Debian image tag (default: `npm-unified:debian`)
- `-AlpineImageTag`: Alpine image tag (default: `npm-unified:alpine`)
- `-OutputFile`: Report output path (default: `docs/image-size-comparison.md`)

**Exit Codes:**
- `0`: Success, target achieved
- `1`: Error, images not found
- `2`: Target not met

### analyze-image-layers.ps1

**Purpose:** Analyze image layers and identify optimization opportunities

**Parameters:**
- `-ImageTag`: Image to analyze (required)
- `-TopLayers`: Number of top layers to show (default: 20)

**Output:**
- Top largest layers
- Directory size analysis
- Large files list
- Common bloat check
- Installed packages list
- Optimization recommendations

## References

- **Requirements:** `requirements.md` - Requirements 11.1-11.5
- **Design:** `design.md` - Image Size Optimization section
- **Tasks:** `tasks.md` - Task 6 and subtasks
- **Dockerfile:** `Dockerfile` - Alpine implementation
- **Baseline:** `Dockerfile.debian-backup` - Debian baseline

---

**Task Status:** ✓ Implementation Complete  
**Scripts Created:**
- `scripts/measure-image-size.ps1`
- `scripts/analyze-image-layers.ps1`
- `docs/task-6-image-size-measurement-guide.md`
