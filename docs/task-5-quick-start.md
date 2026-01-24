# Task 5: Quick Start Guide

## Run All Tests (Recommended)

```powershell
cd nginx-proxy-manager-unified
.\scripts\test-core-functionality.ps1
```

## Run Individual Tests

```powershell
# Test Nginx binary
.\scripts\test-nginx-binary.ps1

# Test Certbot
.\scripts\test-certbot.ps1

# Test s6-overlay
.\scripts\test-s6-overlay.ps1

# Test integration
.\scripts\test-integration.ps1
```

## Prerequisites

1. Docker running
2. Image built: `docker build -t npm-unified:alpine-test .`

## Expected Result

```
✓✓✓ ALL TESTS PASSED ✓✓✓

Task 5 'Verify Core Functionality' completed successfully!

Requirements validated:
  - 10.1, 10.4, 10.6 (Nginx binary)
  - 8.4 (Certbot)
  - 9.4 (s6-overlay)
  - 12.2, 12.3, 12.4 (Integration tests)
```

## Troubleshooting

- **Docker not found**: Install Docker Desktop
- **Image not found**: Run `docker build -t npm-unified:alpine-test .`
- **Port conflicts**: Stop services on ports 8181, 8443
- **Tests fail**: Check `docker logs <container-name>`

## Full Documentation

See `docs/task-5-core-functionality-tests.md` for complete details.
