# Task 8: Security Testing - Quick Reference

## Quick Start

```powershell
# Run all security tests
./scripts/run-security-tests.ps1 -AlpineImage npm-unified:alpine

# Compare with Debian
./scripts/run-security-tests.ps1 -DebianImage npm-unified:debian -AlpineImage npm-unified:alpine
```

## Individual Tests

### Vulnerability Scanning (8.1)
```powershell
# Scan and compare
./scripts/run-security-scan.ps1 -AlpineImage npm-unified:alpine

# Alpine only
./scripts/run-security-scan.ps1 -AlpineImage npm-unified:alpine -SkipDebianScan
```

### SSL/TLS Verification (8.2)
```powershell
# Basic verification
./scripts/verify-ssl-tls.ps1 -ImageName npm-unified:alpine

# With testssl.sh
./scripts/verify-ssl-tls.ps1 -ImageName npm-unified:alpine -UseTestSSL
```

### Security Packages (8.3)
```powershell
# Check packages
./scripts/verify-security-packages.ps1 -ImageName npm-unified:alpine

# Verbose output
./scripts/verify-security-packages.ps1 -ImageName npm-unified:alpine -Verbose
```

## Common Options

```powershell
# Custom output directory
-OutputDir "my-reports"

# Verbose output
-Verbose

# Skip specific tests
-SkipVulnerabilityScan
-SkipSSLVerification
-SkipPackageCheck
-SkipDebianScan
```

## Report Locations

All reports saved to `security-reports/`:
- `*-scan-*.json` - Vulnerability data (JSON)
- `*-scan-*.txt` - Vulnerability data (text)
- `ssl-tls-verification-*.md` - SSL/TLS report
- `security-packages-*.md` - Package report
- `security-test-summary-*.md` - Overall summary

## Success Criteria

### Vulnerability Scanning
- ✓ Alpine ≤ Debian critical/high vulnerabilities
- ✓ No new security issues introduced

### SSL/TLS
- ✓ OpenSSL 1.1.1+ or 3.0+
- ✓ TLS 1.2 and 1.3 supported
- ✓ Strong cipher suites available
- ✓ Certificate generation works
- ✓ Nginx SSL module present

### Security Packages
- ✓ All required packages installed
- ✓ OpenSSL version current
- ✓ No critical packages missing
- ✓ Packages up-to-date

## Exit Codes

- `0` - All tests passed
- `1` - Partial pass (warnings)
- `2` - Tests failed

## Quick Troubleshooting

### Docker Not Available
```powershell
# Check Docker is running
docker version
```

### Image Not Found
```powershell
# Build image first
docker build -t npm-unified:alpine .
```

### Trivy Issues
```powershell
# Trivy runs via Docker
docker run --rm aquasec/trivy:latest --version
```

### Permission Denied
```powershell
# Ensure Docker is accessible
# On Windows: Docker Desktop must be running
```

## CI/CD Integration

```yaml
- name: Security Tests
  run: |
    pwsh ./scripts/run-security-tests.ps1 \
      -AlpineImage npm-unified:alpine \
      -SkipDebianScan

- name: Upload Reports
  uses: actions/upload-artifact@v3
  with:
    name: security-reports
    path: security-reports/
```

## Next Steps

1. Run tests: `./scripts/run-security-tests.ps1`
2. Review reports in `security-reports/`
3. Address any critical findings
4. Document security posture
5. Proceed to Task 9 (if applicable)

## Full Documentation

See `docs/task-8-security-testing-guide.md` for complete documentation.
