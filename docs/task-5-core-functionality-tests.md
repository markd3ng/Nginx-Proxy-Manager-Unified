# Task 5: Core Functionality Verification Guide

## Overview

This document provides instructions for running Task 5 "验证核心功能" (Verify Core Functionality) tests. Task 5 validates that all core components of the Alpine-based Nginx Proxy Manager work correctly.

## Prerequisites

1. **Docker installed and running**
2. **Alpine image built**: `npm-unified:alpine-test`
3. **PowerShell** (for running test scripts)

## Building the Alpine Image

If you haven't built the Alpine image yet:

```powershell
cd nginx-proxy-manager-unified
docker build -t npm-unified:alpine-test .
```

## Running All Tests

To run all subtasks at once:

```powershell
cd nginx-proxy-manager-unified
.\scripts\test-core-functionality.ps1
```

Or if the image is already built:

```powershell
.\scripts\test-core-functionality.ps1 -SkipBuild
```

## Running Individual Subtasks

### Subtask 5.1: Test Nginx Binary

Tests nginx version, modules, configuration, and runtime libraries.

**Requirements validated**: 10.1, 10.4, 10.6

```powershell
.\scripts\test-nginx-binary.ps1
```

**What it tests**:
- ✓ `nginx -v` - Version information
- ✓ `nginx -V` - Compilation options and modules
- ✓ `nginx -t` - Configuration validation
- ✓ Runtime library dependencies

**Expected modules**:
- http_ssl_module
- http_v2_module
- http_realip_module
- http_gzip_static_module
- stream_module
- stream_ssl_module

### Subtask 5.2: Test Certbot Installation

Tests Certbot availability and version.

**Requirements validated**: 8.4

```powershell
.\scripts\test-certbot.ps1
```

**What it tests**:
- ✓ `certbot` command availability
- ✓ `certbot --version` - Version information
- ✓ `certbot --help` - Basic functionality

### Subtask 5.3: Test s6-overlay Compatibility

Tests s6-overlay installation and service startup.

**Requirements validated**: 9.4

```powershell
.\scripts\test-s6-overlay.ps1
```

**What it tests**:
- ✓ s6-overlay installation
- ✓ Container startup with s6
- ✓ Service initialization
- ✓ Log analysis for errors

### Subtask 5.4: Run Integration Tests

Tests basic integration functionality including proxy, API, and SSL.

**Requirements validated**: 12.2, 12.3, 12.4

```powershell
.\scripts\test-integration.ps1
```

**What it tests**:
- ✓ Basic HTTP proxy functionality
- ✓ API endpoint accessibility
- ✓ SSL/TLS capability
- ✓ Service stability

## Test Output

Each test script provides:
- ✓ Green checkmarks for passed tests
- ✗ Red X marks for failed tests
- ⚠ Yellow warnings for inconclusive tests
- Detailed error messages
- Summary statistics

### Example Output

```
========================================
Task 5.1: Testing Nginx Binary
========================================

[Test 1/4] Running nginx -v to verify version...
✓ nginx -v succeeded
  Version: nginx version: nginx/1.29.4

[Test 2/4] Running nginx -V to check compilation options and modules...
✓ nginx -V succeeded
  ✓ Found module: http_ssl_module
  ✓ Found module: http_v2_module
  ...

========================================
Test Summary
========================================
Tests Passed: 4
Tests Failed: 0

✓ All Nginx binary tests passed!
  Requirements validated: 10.1, 10.4, 10.6
```

## Troubleshooting

### Test Failures

If tests fail, check:

1. **Image build**: Ensure the Alpine image built successfully
2. **Docker daemon**: Verify Docker is running
3. **Port conflicts**: Ensure test ports (8181, 8443) are available
4. **Container logs**: Review logs for specific errors

### Common Issues

#### Nginx Binary Tests Fail

**Issue**: `nginx -v` or `nginx -V` fails

**Solution**:
- Check if Nginx binary was downloaded correctly in Stage 4
- Verify runtime libraries are installed
- Check Dockerfile for nginx-downloader stage

#### Certbot Tests Fail

**Issue**: `certbot` command not found

**Solution**:
- Check certbot-builder stage in Dockerfile
- Verify Python venv is copied correctly
- Ensure PATH includes `/opt/certbot/bin`

#### s6-overlay Tests Fail

**Issue**: Container stops immediately or services don't start

**Solution**:
- Check s6-overlay installation in Dockerfile
- Verify `/init` exists and is executable
- Review s6 service scripts for Alpine compatibility
- Check container logs for s6 errors

#### Integration Tests Fail

**Issue**: Service not responding or container crashes

**Solution**:
- Increase startup timeout
- Check for port conflicts
- Review container logs
- Verify all dependencies are installed

## Manual Verification

For additional verification, you can manually test:

### 1. Start Container

```powershell
docker run -d --name npm-test -p 81:81 -p 443:443 npm-unified:alpine-test
```

### 2. Check Nginx

```powershell
docker exec npm-test nginx -v
docker exec npm-test nginx -V
docker exec npm-test nginx -t
```

### 3. Check Certbot

```powershell
docker exec npm-test certbot --version
```

### 4. Check Services

```powershell
docker exec npm-test ps aux
docker logs npm-test
```

### 5. Test HTTP

```powershell
curl http://localhost:81
```

### 6. Cleanup

```powershell
docker stop npm-test
docker rm npm-test
```

## Success Criteria

All tests pass when:

- ✓ Nginx binary runs and shows correct version
- ✓ All required Nginx modules are present
- ✓ Nginx configuration is valid
- ✓ Certbot is installed and functional
- ✓ s6-overlay starts all services successfully
- ✓ Container remains stable
- ✓ HTTP/HTTPS endpoints respond
- ✓ No critical errors in logs

## Next Steps

After Task 5 passes:

1. **Task 6**: Measure and verify image size reduction
2. **Task 7**: Run performance tests
3. **Task 8**: Run security tests
4. **Task 9**: Test multi-architecture builds

## Requirements Mapping

| Subtask | Requirements | Description |
|---------|-------------|-------------|
| 5.1 | 10.1, 10.4, 10.6 | Nginx binary functionality |
| 5.2 | 8.4 | Certbot installation |
| 5.3 | 9.4 | s6-overlay compatibility |
| 5.4 | 12.2, 12.3, 12.4 | Integration tests |

## Additional Notes

### Test Environment

- Tests use temporary containers that are cleaned up automatically
- Test ports: 8181 (HTTP), 8443 (HTTPS)
- Container names include random suffixes to avoid conflicts

### Test Duration

- Subtask 5.1: ~10 seconds
- Subtask 5.2: ~5 seconds
- Subtask 5.3: ~30 seconds (includes startup wait)
- Subtask 5.4: ~60 seconds (includes service initialization)
- **Total**: ~2 minutes

### Continuous Integration

These tests can be integrated into CI/CD pipelines:

```yaml
# Example GitHub Actions workflow
- name: Run Core Functionality Tests
  run: |
    docker build -t npm-unified:alpine-test .
    pwsh ./scripts/test-core-functionality.ps1 -SkipBuild
```

## Support

If you encounter issues:

1. Review test output for specific error messages
2. Check container logs: `docker logs <container-name>`
3. Verify Dockerfile changes are correct
4. Consult the Alpine migration documentation
5. Review requirements and design documents

## References

- Requirements: `.kiro/specs/alpine-migration/requirements.md`
- Design: `.kiro/specs/alpine-migration/design.md`
- Tasks: `.kiro/specs/alpine-migration/tasks.md`
- Strategy Decision: `docs/alpine-migration-strategy-decision.md`
