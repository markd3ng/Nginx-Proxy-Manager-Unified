# Alpine Migration Scripts

This directory contains scripts for the Alpine Linux migration project.

## Image Size Measurement (Task 6)

### measure-image-size.ps1

Measures and compares Docker image sizes between Debian and Alpine versions.

**Usage:**
```powershell
.\scripts\measure-image-size.ps1 [-DebianImageTag <tag>] [-AlpineImageTag <tag>] [-OutputFile <path>]
```

**Features:**
- Measures both image sizes in bytes
- Calculates size reduction (absolute and percentage)
- Validates >= 100MB target
- Generates detailed markdown report
- Includes layer analysis

**Exit Codes:**
- `0` - Success, target achieved
- `1` - Error, images not found
- `2` - Target not met

**Example:**
```powershell
# Default usage
.\scripts\measure-image-size.ps1

# Custom tags
.\scripts\measure-image-size.ps1 -DebianImageTag "npm:debian" -AlpineImageTag "npm:alpine"
```

### analyze-image-layers.ps1

Analyzes Docker image layers to identify optimization opportunities.

**Usage:**
```powershell
.\scripts\analyze-image-layers.ps1 -ImageTag <tag> [-TopLayers <count>]
```

**Features:**
- Shows largest layers
- Analyzes directory sizes
- Finds large files (> 10MB)
- Checks for common bloat
- Lists installed packages
- Provides optimization recommendations

**Example:**
```powershell
# Analyze Alpine image
.\scripts\analyze-image-layers.ps1 -ImageTag "npm-unified:alpine"

# Show top 30 layers
.\scripts\analyze-image-layers.ps1 -ImageTag "npm-unified:alpine" -TopLayers 30
```

## Performance Testing (Task 7)

### run-performance-tests.ps1

Runs comprehensive performance benchmarks comparing Debian and Alpine images.

**Usage:**
```powershell
.\scripts\run-performance-tests.ps1 [-DebianImageTag <tag>] [-AlpineImageTag <tag>] [-Duration <seconds>] [-Connections <count>] [-Threads <count>] [-OutputFile <path>]
```

**Features:**
- Measures HTTP throughput (requests/second)
- Measures latency percentiles (P50, P95, P99)
- Monitors CPU and memory usage
- Tracks startup time
- Compares Debian vs Alpine performance
- Validates < 10% degradation target
- Generates detailed performance report
- Supports wrk, Apache Bench, or curl

**Parameters:**
- `-DebianImageTag` - Debian baseline image (default: npm-unified:debian)
- `-AlpineImageTag` - Alpine migration image (default: npm-unified:alpine)
- `-Duration` - Test duration in seconds (default: 30)
- `-Connections` - Concurrent connections (default: 100)
- `-Threads` - Number of threads (default: 4)
- `-OutputFile` - Report output path (default: docs/performance-comparison.md)
- `-SkipDebian` - Skip Debian baseline tests
- `-SkipAlpine` - Skip Alpine tests

**Exit Codes:**
- `0` - Success, performance target met (< 10% degradation)
- `1` - Error, test failed
- `2` - Target not met, optimization needed

**Example:**
```powershell
# Basic test (30s, 100 connections)
.\scripts\run-performance-tests.ps1

# Extended test (60s, 200 connections)
.\scripts\run-performance-tests.ps1 -Duration 60 -Connections 200

# Skip Debian baseline (use previous results)
.\scripts\run-performance-tests.ps1 -SkipDebian
```

**Requirements:**
- Docker running
- Both images built
- Optional: wrk or Apache Bench for accurate measurements

**Output:**
- Console: Real-time test progress and results
- File: `docs/performance-comparison.md` - Detailed comparison report

## Security Testing (Task 8)

### run-security-tests.ps1

Comprehensive security testing suite that runs all security validation tests.

**Usage:**
```powershell
.\scripts\run-security-tests.ps1 [-DebianImage <tag>] [-AlpineImage <tag>] [-OutputDir <path>]
```

**Features:**
- Runs vulnerability scanning with Trivy
- Verifies SSL/TLS functionality
- Checks security package versions
- Compares Debian vs Alpine security posture
- Generates comprehensive security reports
- Validates all security requirements

**Parameters:**
- `-DebianImage` - Debian baseline image (default: npm-unified:debian)
- `-AlpineImage` - Alpine migration image (default: npm-unified:alpine)
- `-OutputDir` - Report output directory (default: security-reports)
- `-SkipVulnerabilityScan` - Skip Trivy vulnerability scanning
- `-SkipSSLVerification` - Skip SSL/TLS verification
- `-SkipPackageCheck` - Skip security package checks
- `-SkipDebianScan` - Skip Debian image scanning
- `-Verbose` - Show detailed output

**Exit Codes:**
- `0` - All tests passed
- `1` - Some tests passed with warnings
- `2` - Tests failed

**Example:**
```powershell
# Run all security tests
.\scripts\run-security-tests.ps1

# Compare with Debian
.\scripts\run-security-tests.ps1 -DebianImage npm-unified:debian -AlpineImage npm-unified:alpine

# Skip Debian comparison
.\scripts\run-security-tests.ps1 -AlpineImage npm-unified:alpine -SkipDebianScan
```

### run-security-scan.ps1

Runs Trivy vulnerability scanning on Docker images.

**Usage:**
```powershell
.\scripts\run-security-scan.ps1 [-DebianImage <tag>] [-AlpineImage <tag>] [-OutputDir <path>]
```

**Features:**
- Scans images with Trivy
- Compares vulnerability counts by severity
- Validates Alpine doesn't introduce new vulnerabilities
- Generates JSON and text reports
- Creates comparison summary

**Example:**
```powershell
# Scan and compare both images
.\scripts\run-security-scan.ps1 -DebianImage npm-unified:debian -AlpineImage npm-unified:alpine

# Scan only Alpine
.\scripts\run-security-scan.ps1 -AlpineImage npm-unified:alpine -SkipDebianScan
```

### verify-ssl-tls.ps1

Verifies SSL/TLS functionality and security standards compliance.

**Usage:**
```powershell
.\scripts\verify-ssl-tls.ps1 [-ImageName <tag>] [-OutputDir <path>]
```

**Features:**
- Checks OpenSSL version and availability
- Verifies TLS protocol support
- Tests cipher suite configuration
- Validates certificate generation
- Checks Nginx SSL module
- Verifies SSL/TLS libraries

**Example:**
```powershell
# Basic SSL/TLS verification
.\scripts\verify-ssl-tls.ps1 -ImageName npm-unified:alpine

# With testssl.sh integration
.\scripts\verify-ssl-tls.ps1 -ImageName npm-unified:alpine -UseTestSSL
```

### verify-security-packages.ps1

Verifies security-critical packages are installed and up-to-date.

**Usage:**
```powershell
.\scripts\verify-security-packages.ps1 [-ImageName <tag>] [-OutputDir <path>]
```

**Features:**
- Checks OpenSSL version
- Verifies CA certificates
- Checks security-critical packages
- Validates package versions
- Checks for available updates
- Verifies system libraries

**Example:**
```powershell
# Check security packages
.\scripts\verify-security-packages.ps1 -ImageName npm-unified:alpine

# Verbose output
.\scripts\verify-security-packages.ps1 -ImageName npm-unified:alpine -Verbose
```

## Multi-Architecture Testing (Task 9)

### test-multi-arch.ps1

Master multi-architecture testing script that builds and tests images for both amd64 and arm64 architectures.

**Usage:**
```powershell
.\scripts\test-multi-arch.ps1 [-Architecture <arch>] [-ImageTag <tag>] [-SkipBuild] [-QuickTest]
```

**Features:**
- Tests both amd64 and arm64 architectures
- Supports quick and full test modes
- Verifies image architecture correctness
- Runs comprehensive functional tests
- Provides detailed per-architecture reporting
- Validates Requirements 3.4 and 12.5

**Parameters:**
- `-Architecture` - Which architecture(s) to test: "amd64", "arm64", or "all" (default: "all")
- `-ImageTag` - Base image tag (default: npm-unified:alpine-multiarch-test)
- `-SkipBuild` - Skip building and use existing images
- `-QuickTest` - Run quick tests only (faster, less comprehensive)

**Exit Codes:**
- `0` - All architectures passed
- `1` - Some architectures failed

**Example:**
```powershell
# Test all architectures (full tests)
.\scripts\test-multi-arch.ps1

# Test specific architecture
.\scripts\test-multi-arch.ps1 -Architecture amd64

# Quick test mode (faster)
.\scripts\test-multi-arch.ps1 -QuickTest

# Use existing images
.\scripts\test-multi-arch.ps1 -SkipBuild
```

### test-arch-amd64.ps1

Tests amd64 architecture specifically (Task 9.1).

**Usage:**
```powershell
.\scripts\test-arch-amd64.ps1 [-ImageTag <tag>] [-SkipBuild] [-QuickTest]
```

**Features:**
- Builds and tests amd64 image
- Verifies architecture correctness
- Runs functional tests
- Wrapper around test-multi-arch.ps1

**Example:**
```powershell
# Full test
.\scripts\test-arch-amd64.ps1

# Quick test
.\scripts\test-arch-amd64.ps1 -QuickTest
```

### test-arch-arm64.ps1

Tests arm64 architecture specifically (Task 9.2).

**Usage:**
```powershell
.\scripts\test-arch-arm64.ps1 [-ImageTag <tag>] [-SkipBuild] [-QuickTest]
```

**Features:**
- Builds and tests arm64 image
- Verifies architecture correctness
- Runs functional tests
- Wrapper around test-multi-arch.ps1

**Example:**
```powershell
# Full test
.\scripts\test-arch-arm64.ps1

# Quick test
.\scripts\test-arch-arm64.ps1 -QuickTest
```

**Prerequisites:**
- Docker Buildx installed and configured
- QEMU support for cross-platform builds (if building for different architecture)

**Test Modes:**

*Quick Test Mode:*
- Architecture verification
- Container start test
- Container stability check
- Nginx binary test
- Duration: ~30-60 seconds per architecture

*Full Test Mode:*
- All quick tests
- Complete core functionality suite
- Nginx binary tests
- Certbot tests
- s6-overlay tests
- Integration tests
- Duration: ~3-5 minutes per architecture

## Core Functionality Testing (Task 5)

### test-nginx-binary.ps1

Tests Nginx binary functionality in the Alpine container.

**Usage:**
```powershell
.\scripts\test-nginx-binary.ps1 [-ImageTag <tag>] [-ContainerName <name>]
```

### test-certbot.ps1

Tests Certbot installation and functionality.

**Usage:**
```powershell
.\scripts\test-certbot.ps1 [-ImageTag <tag>] [-ContainerName <name>]
```

### test-s6-overlay.ps1

Tests s6-overlay compatibility and service startup.

**Usage:**
```powershell
.\scripts\test-s6-overlay.ps1 [-ImageTag <tag>] [-ContainerName <name>]
```

### test-integration.ps1

Runs integration tests for proxy functionality.

**Usage:**
```powershell
.\scripts\test-integration.ps1 [-ImageTag <tag>]
```

### test-core-functionality.ps1

Comprehensive test suite for all core functionality.

**Usage:**
```powershell
.\scripts\test-core-functionality.ps1 [-ImageTag <tag>]
```

## Basic Functionality Testing (Task 4)

### test-basic-functionality.ps1

Tests basic container functionality and health checks.

**Usage:**
```powershell
.\scripts\test-basic-functionality.ps1 [-ImageTag <tag>] [-ContainerName <name>]
```

## Nginx Verification (Task 1)

### verify-alpine-nginx.ps1

Verifies Alpine Nginx binary availability and compatibility.

**Usage:**
```powershell
.\scripts\verify-alpine-nginx.ps1
```

### verify-alpine-nginx-simple.ps1

Simplified verification script for Alpine Nginx.

**Usage:**
```powershell
.\scripts\verify-alpine-nginx-simple.ps1
```

### verify-alpine-nginx-download-only.ps1

Tests downloading Alpine Nginx binaries without full verification.

**Usage:**
```powershell
.\scripts\verify-alpine-nginx-download-only.ps1
```

## Configuration Files

### package-mappings.json

Debian to Alpine package name mappings for the migration.

**Format:**
```json
{
  "mappings": [
    {
      "debian": "package-name",
      "alpine": "alpine-package",
      "notes": "Description"
    }
  ]
}
```

## Documentation

For detailed guides, see:
- `docs/task-9-multi-arch-testing-guide.md` - Multi-architecture testing guide
- `docs/task-8-security-testing-guide.md` - Security testing guide
- `docs/task-7.1-performance-testing-guide.md` - Performance testing guide
- `docs/task-7.1-quick-reference.md` - Performance testing quick reference
- `docs/task-6-image-size-measurement-guide.md` - Image size measurement
- `docs/task-6-quick-reference.md` - Quick reference
- `docs/task-5-core-functionality-tests.md` - Core functionality testing
- `docs/task-4.2-functionality-verification-guide.md` - Basic functionality
- `docs/alpine-migration-quick-reference.md` - Overall migration guide

## Requirements

- PowerShell 7+ (for .ps1 scripts)
- Docker installed and running
- Appropriate images built

## Common Workflows

### Measure Image Sizes
```powershell
# Build both images
docker build -f Dockerfile.debian-backup -t npm-unified:debian .
docker build -t npm-unified:alpine .

# Measure and compare
.\scripts\measure-image-size.ps1

# If target not met, analyze
.\scripts\analyze-image-layers.ps1 -ImageTag "npm-unified:alpine"
```

### Run Performance Tests
```powershell
# Build both images
docker build -f Dockerfile.debian-backup -t npm-unified:debian .
docker build -t npm-unified:alpine .

# Run performance benchmarks
.\scripts\run-performance-tests.ps1

# Extended test with more load
.\scripts\run-performance-tests.ps1 -Duration 60 -Connections 200

# Review results
cat docs/performance-comparison.md
```

### Run Security Tests
```powershell
# Build both images
docker build -f Dockerfile.debian-backup -t npm-unified:debian .
docker build -t npm-unified:alpine .

# Run all security tests
.\scripts\run-security-tests.ps1

# Run individual security tests
.\scripts\run-security-scan.ps1 -AlpineImage npm-unified:alpine
.\scripts\verify-ssl-tls.ps1 -ImageName npm-unified:alpine
.\scripts\verify-security-packages.ps1 -ImageName npm-unified:alpine

# Review reports
ls security-reports/
```

### Test Core Functionality
```powershell
# Run all core tests
.\scripts\test-core-functionality.ps1 -ImageTag "npm-unified:alpine"

# Or run individual tests
.\scripts\test-nginx-binary.ps1 -ImageTag "npm-unified:alpine"
.\scripts\test-certbot.ps1 -ImageTag "npm-unified:alpine"
.\scripts\test-s6-overlay.ps1 -ImageTag "npm-unified:alpine"
```

### Test Multi-Architecture Support
```powershell
# Test both architectures (quick mode)
.\scripts\test-multi-arch.ps1 -QuickTest

# Test both architectures (full tests)
.\scripts\test-multi-arch.ps1

# Test specific architecture
.\scripts\test-arch-amd64.ps1 -QuickTest
.\scripts\test-arch-arm64.ps1 -QuickTest

# Use existing images
.\scripts\test-multi-arch.ps1 -SkipBuild -QuickTest
```

### Verify Basic Functionality
```powershell
# Test basic container startup and health
.\scripts\test-basic-functionality.ps1 -ImageTag "npm-unified:alpine"
```

## Exit Codes

Most scripts follow this convention:
- `0` - Success
- `1` - Error or failure
- `2` - Target/validation not met (for measurement scripts)

## Contributing

When adding new scripts:
1. Use PowerShell for Windows compatibility
2. Include parameter documentation
3. Implement proper error handling
4. Return appropriate exit codes
5. Update this README
6. Add corresponding documentation in `docs/`

## License

Same as the main project.
