# Task 8: Security Testing and Verification Guide

## Overview

This guide covers Task 8 of the Alpine migration: Security Testing and Verification. This task validates that the Alpine-based image maintains or improves the security posture compared to the Debian-based image.

**Requirements Validated:**
- 17.1: Security package versions
- 17.2: SSL/TLS functionality
- 17.3: Vulnerability scanning
- 17.5: Security posture maintenance

## Sub-tasks

### 8.1: Vulnerability Scanning

**Purpose:** Compare vulnerability counts between Debian and Alpine images using Trivy.

**Script:** `scripts/run-security-scan.ps1`

**Usage:**
```powershell
# Scan both images and compare
./scripts/run-security-scan.ps1 -DebianImage npm-unified:debian -AlpineImage npm-unified:alpine

# Scan only Alpine image
./scripts/run-security-scan.ps1 -AlpineImage npm-unified:alpine -SkipDebianScan

# Verbose output
./scripts/run-security-scan.ps1 -AlpineImage npm-unified:alpine -Verbose
```

**What it checks:**
- Critical vulnerabilities
- High severity vulnerabilities
- Medium and low severity vulnerabilities
- Total vulnerability count comparison
- Validates Alpine doesn't introduce new critical/high vulnerabilities

**Success Criteria:**
- Alpine image has equal or fewer critical/high vulnerabilities than Debian
- No new security issues introduced by Alpine migration

### 8.2: SSL/TLS Verification

**Purpose:** Verify SSL/TLS functionality and security standards compliance.

**Script:** `scripts/verify-ssl-tls.ps1`

**Usage:**
```powershell
# Basic SSL/TLS verification
./scripts/verify-ssl-tls.ps1 -ImageName npm-unified:alpine

# With testssl.sh integration (if available)
./scripts/verify-ssl-tls.ps1 -ImageName npm-unified:alpine -UseTestSSL

# Custom ports
./scripts/verify-ssl-tls.ps1 -ImageName npm-unified:alpine -HttpPort 8180 -HttpsPort 8443
```

**What it checks:**
- OpenSSL availability and version
- Supported TLS protocols (TLS 1.2, TLS 1.3)
- Available cipher suites
- Certificate generation capability
- Nginx SSL module compilation
- SSL/TLS library presence

**Success Criteria:**
- OpenSSL 1.1.1+ or 3.0+ is available
- TLS 1.2 and 1.3 protocols supported
- Strong cipher suites available
- Certificate generation works
- Nginx SSL module is compiled in

### 8.3: Security Package Verification

**Purpose:** Verify security-critical packages are installed and up-to-date.

**Script:** `scripts/verify-security-packages.ps1`

**Usage:**
```powershell
# Check security packages
./scripts/verify-security-packages.ps1 -ImageName npm-unified:alpine

# Verbose output
./scripts/verify-security-packages.ps1 -ImageName npm-unified:alpine -Verbose
```

**What it checks:**
- OpenSSL version and status
- CA certificates
- curl (with SSL support)
- musl libc version
- Python and Node.js versions
- System libraries (zlib, pcre2)
- Available package updates

**Success Criteria:**
- All required security packages installed
- OpenSSL is version 1.1.1+ or 3.0+
- No critical packages missing
- Packages are reasonably up-to-date

## Comprehensive Testing

**Script:** `scripts/run-security-tests.ps1`

This script runs all three sub-tasks in sequence and generates a comprehensive summary report.

**Usage:**
```powershell
# Run all security tests
./scripts/run-security-tests.ps1 -AlpineImage npm-unified:alpine

# Compare with Debian image
./scripts/run-security-tests.ps1 -DebianImage npm-unified:debian -AlpineImage npm-unified:alpine

# Skip specific tests
./scripts/run-security-tests.ps1 -AlpineImage npm-unified:alpine -SkipVulnerabilityScan
./scripts/run-security-tests.ps1 -AlpineImage npm-unified:alpine -SkipSSLVerification
./scripts/run-security-tests.ps1 -AlpineImage npm-unified:alpine -SkipPackageCheck

# Custom output directory
./scripts/run-security-tests.ps1 -AlpineImage npm-unified:alpine -OutputDir my-security-reports
```

## Report Files

All security tests generate detailed reports in the `security-reports/` directory:

### Vulnerability Scanning Reports
- `debian-scan-{timestamp}.json` - Debian image vulnerabilities (JSON)
- `debian-scan-{timestamp}.txt` - Debian image vulnerabilities (human-readable)
- `alpine-scan-{timestamp}.json` - Alpine image vulnerabilities (JSON)
- `alpine-scan-{timestamp}.txt` - Alpine image vulnerabilities (human-readable)
- `security-scan-summary-{timestamp}.md` - Comparison summary

### SSL/TLS Verification Report
- `ssl-tls-verification-{timestamp}.md` - SSL/TLS functionality report

### Security Package Report
- `security-packages-{timestamp}.md` - Package version report

### Comprehensive Summary
- `security-test-summary-{timestamp}.md` - Overall security testing summary

## Interpreting Results

### Vulnerability Severity Levels

- **CRITICAL**: Immediate action required, exploitable vulnerabilities
- **HIGH**: Should be addressed soon, significant security risk
- **MEDIUM**: Should be addressed, moderate security risk
- **LOW**: Minor issues, low security risk
- **UNKNOWN**: Severity not determined

### Success Indicators

✓ **PASS**: All tests passed, security requirements met
⚠ **PARTIAL PASS**: Some tests passed, review warnings
✗ **FAIL**: Tests failed, issues must be addressed

### Common Issues and Solutions

#### High Vulnerability Count

**Issue:** Alpine image has more vulnerabilities than expected

**Solutions:**
1. Check if vulnerabilities are in base packages or application packages
2. Review if vulnerabilities have available fixes
3. Consider if vulnerabilities are false positives
4. Update Alpine base image version
5. Rebuild with latest package versions

#### OpenSSL Version Outdated

**Issue:** OpenSSL version is older than 1.1.1

**Solutions:**
1. Update Alpine base image to latest version
2. Explicitly install latest OpenSSL package
3. Check Alpine package repository for updates

#### Missing Security Packages

**Issue:** Required security packages not found

**Solutions:**
1. Review Dockerfile package installation
2. Check package name mappings
3. Verify packages are available in Alpine repositories
4. Install missing packages in Dockerfile

#### SSL/TLS Tests Failing

**Issue:** SSL/TLS functionality tests fail

**Solutions:**
1. Verify OpenSSL is installed
2. Check Nginx compilation includes SSL module
3. Verify SSL libraries are present
4. Check container startup logs for errors

## Security Best Practices

### Image Building

1. **Use specific Alpine version**: Pin to `alpine:3.19` or specific version
2. **Minimize packages**: Only install required packages
3. **Update regularly**: Rebuild images to get security updates
4. **Multi-stage builds**: Use multi-stage builds to reduce final image size
5. **No secrets in images**: Never include secrets in Docker images

### SSL/TLS Configuration

1. **TLS 1.2 minimum**: Disable TLS 1.0 and 1.1
2. **Strong ciphers only**: Use HIGH:!aNULL:!MD5:!3DES cipher suite
3. **Valid certificates**: Use trusted certificates in production
4. **HSTS enabled**: Enable HTTP Strict Transport Security
5. **OCSP stapling**: Enable for certificate validation

### Runtime Security

1. **Run as non-root**: Use non-root user in container
2. **Read-only filesystem**: Mount root filesystem as read-only where possible
3. **Resource limits**: Set CPU and memory limits
4. **Network isolation**: Use Docker networks for isolation
5. **Security scanning**: Scan images regularly with Trivy

### Monitoring and Maintenance

1. **Regular scans**: Schedule vulnerability scans weekly
2. **Update monitoring**: Monitor for package updates
3. **CVE tracking**: Subscribe to Alpine security advisories
4. **Audit logs**: Enable and review security logs
5. **Incident response**: Have a plan for security incidents

## Integration with CI/CD

### GitHub Actions Example

```yaml
name: Security Testing

on:
  push:
    branches: [ main ]
  pull_request:
    branches: [ main ]
  schedule:
    - cron: '0 0 * * 0'  # Weekly

jobs:
  security-tests:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Build Alpine image
        run: docker build -t npm-unified:alpine .
      
      - name: Run security tests
        run: |
          pwsh ./scripts/run-security-tests.ps1 \
            -AlpineImage npm-unified:alpine \
            -SkipDebianScan
      
      - name: Upload reports
        uses: actions/upload-artifact@v3
        if: always()
        with:
          name: security-reports
          path: security-reports/
      
      - name: Check for critical vulnerabilities
        run: |
          # Fail if critical vulnerabilities found
          if grep -q "CRITICAL.*[1-9]" security-reports/alpine-scan-*.txt; then
            echo "Critical vulnerabilities found!"
            exit 1
          fi
```

## Troubleshooting

### Trivy Not Available

**Error:** "Trivy is not available"

**Solution:**
```powershell
# Trivy runs via Docker, ensure Docker is running
docker run --rm aquasec/trivy:latest --version
```

### Container Won't Start

**Error:** Container fails to start for testing

**Solution:**
```powershell
# Check image exists
docker images npm-unified:alpine

# Check Docker logs
docker logs npm-ssl-test

# Try manual start
docker run -it --rm npm-unified:alpine sh
```

### Permission Denied

**Error:** Permission denied accessing Docker socket

**Solution:**
```powershell
# On Windows, ensure Docker Desktop is running
# On Linux, add user to docker group
sudo usermod -aG docker $USER
```

### Reports Not Generated

**Error:** Report files not created

**Solution:**
```powershell
# Check output directory exists and is writable
Test-Path security-reports
New-Item -ItemType Directory -Path security-reports -Force

# Check script execution policy
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
```

## Next Steps

After completing Task 8:

1. **Review all reports**: Check for any security issues
2. **Address findings**: Fix any critical or high severity issues
3. **Document exceptions**: Document any accepted risks
4. **Update documentation**: Add security findings to migration docs
5. **Proceed to Task 9**: Multi-architecture testing (if applicable)

## References

- [Trivy Documentation](https://aquasecurity.github.io/trivy/)
- [Alpine Linux Security](https://alpinelinux.org/security/)
- [OpenSSL Documentation](https://www.openssl.org/docs/)
- [Mozilla SSL Configuration Generator](https://ssl-config.mozilla.org/)
- [OWASP TLS Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Transport_Layer_Protection_Cheat_Sheet.html)
