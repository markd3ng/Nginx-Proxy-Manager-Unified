# Test Scripts Documentation

This directory contains test scripts for the Alpine Linux migration project.

## Task 5: Core Functionality Tests

### Master Test Script

**`test-core-functionality.ps1`** - Runs all Task 5 subtasks

```powershell
# Run all tests with build
.\test-core-functionality.ps1

# Run all tests (skip build)
.\test-core-functionality.ps1 -SkipBuild

# Use custom image tag
.\test-core-functionality.ps1 -ImageTag "my-image:tag"
```

### Individual Test Scripts

#### `test-nginx-binary.ps1`

Tests Nginx binary functionality (Task 5.1)

**Tests**:
- nginx -v (version)
- nginx -V (modules)
- nginx -t (configuration)
- Runtime libraries

**Requirements**: 10.1, 10.4, 10.6

```powershell
.\test-nginx-binary.ps1
.\test-nginx-binary.ps1 -ImageTag "custom:tag"
```

#### `test-certbot.ps1`

Tests Certbot installation (Task 5.2)

**Tests**:
- certbot command availability
- certbot --version
- certbot --help

**Requirements**: 8.4

```powershell
.\test-certbot.ps1
.\test-certbot.ps1 -ImageTag "custom:tag"
```

#### `test-s6-overlay.ps1`

Tests s6-overlay compatibility (Task 5.3)

**Tests**:
- s6-overlay installation
- Service startup
- Log analysis

**Requirements**: 9.4

```powershell
.\test-s6-overlay.ps1
.\test-s6-overlay.ps1 -ImageTag "custom:tag" -StartupTimeout 60
```

#### `test-integration.ps1`

Tests integration functionality (Task 5.4)

**Tests**:
- HTTP proxy
- API endpoints
- SSL/TLS capability
- Service stability

**Requirements**: 12.2, 12.3, 12.4

```powershell
.\test-integration.ps1
.\test-integration.ps1 -ImageTag "custom:tag" -TestTimeout 120
```

## Other Test Scripts

### `test-basic-functionality.ps1`

Basic functionality test from Task 4.2

```powershell
.\test-basic-functionality.ps1
```

### Alpine Nginx Verification Scripts

- `verify-alpine-nginx.ps1` - Full verification
- `verify-alpine-nginx-simple.ps1` - Simplified verification
- `verify-alpine-nginx-download-only.ps1` - Download verification only
- `verify-alpine-nginx.sh` - Bash version

## Exit Codes

All test scripts follow this convention:

- `0` - All tests passed
- `1` - One or more tests failed

## Common Parameters

| Parameter | Description | Default |
|-----------|-------------|---------|
| `-ImageTag` | Docker image tag to test | `npm-unified:alpine-test` |
| `-SkipBuild` | Skip image build step | `false` |
| `-StartupTimeout` | Service startup timeout (seconds) | `30` |
| `-TestTimeout` | Test execution timeout (seconds) | `120` |

## Output Format

All scripts provide:

- ✓ Green checkmarks for passed tests
- ✗ Red X marks for failed tests
- ⚠ Yellow warnings for inconclusive tests
- Detailed error messages
- Summary statistics

## CI/CD Integration

Example GitHub Actions usage:

```yaml
- name: Run Core Functionality Tests
  run: |
    docker build -t npm-unified:alpine-test .
    pwsh ./scripts/test-core-functionality.ps1 -SkipBuild
```

## Documentation

- **Quick Start**: `../docs/task-5-quick-start.md`
- **Full Guide**: `../docs/task-5-core-functionality-tests.md`
- **Summary**: `../docs/task-5-summary.md`

## Requirements Mapping

| Script | Requirements | Task |
|--------|--------------|------|
| test-nginx-binary.ps1 | 10.1, 10.4, 10.6 | 5.1 |
| test-certbot.ps1 | 8.4 | 5.2 |
| test-s6-overlay.ps1 | 9.4 | 5.3 |
| test-integration.ps1 | 12.2, 12.3, 12.4 | 5.4 |

## Support

For issues or questions:

1. Check script output for error messages
2. Review container logs: `docker logs <container>`
3. Consult documentation in `../docs/`
4. Review requirements: `../.kiro/specs/alpine-migration/requirements.md`
