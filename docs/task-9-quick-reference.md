# Task 9: Multi-Architecture Testing - Quick Reference

## Quick Start

```powershell
# Test both architectures (quick mode)
.\scripts\test-multi-arch.ps1 -QuickTest

# Test both architectures (full tests)
.\scripts\test-multi-arch.ps1

# Test specific architecture
.\scripts\test-arch-amd64.ps1 -QuickTest
.\scripts\test-arch-arm64.ps1 -QuickTest
```

## Prerequisites

```powershell
# Check Docker Buildx
docker buildx version

# Install QEMU (if needed)
docker run --privileged --rm tonistiigi/binfmt --install all
```

## Test Modes

| Mode | Duration | Tests | Use Case |
|------|----------|-------|----------|
| Quick | ~1-2 min | Basic validation | Fast iteration, CI/CD |
| Full | ~6-10 min | Comprehensive | Final validation, release |

## Common Commands

```powershell
# Quick test all architectures
.\scripts\test-multi-arch.ps1 -QuickTest

# Full test all architectures
.\scripts\test-multi-arch.ps1

# Test amd64 only
.\scripts\test-arch-amd64.ps1 -QuickTest

# Test arm64 only
.\scripts\test-arch-arm64.ps1 -QuickTest

# Use existing images (skip build)
.\scripts\test-multi-arch.ps1 -SkipBuild -QuickTest

# Custom image tag
.\scripts\test-multi-arch.ps1 -ImageTag "my-image:test" -QuickTest
```

## Build Commands

```powershell
# Build amd64 image
docker buildx build --platform linux/amd64 --tag npm-unified:alpine-amd64 --load .

# Build arm64 image
docker buildx build --platform linux/arm64 --tag npm-unified:alpine-arm64 --load .

# Build both architectures
docker buildx build --platform linux/amd64,linux/arm64 --tag npm-unified:alpine-multiarch .
```

## Success Criteria

✅ Both architectures build successfully  
✅ Architecture verification passes  
✅ Containers start without errors  
✅ Nginx binary works on both  
✅ All functional tests pass  

## Exit Codes

- `0` - All tests passed
- `1` - Some tests failed

## Troubleshooting

### Buildx Not Found
```powershell
docker buildx install
docker buildx create --name multiarch-builder --use
```

### Cross-Platform Build Slow
- Expected: 2-5x slower with QEMU
- Use quick test mode
- Consider native hardware

### Architecture Mismatch
```powershell
# Verify image architecture
docker inspect --format='{{.Architecture}}' <image>

# Rebuild with explicit platform
docker buildx build --platform linux/amd64 --tag <image> --load .
```

## Files

- `scripts/test-multi-arch.ps1` - Master test script
- `scripts/test-arch-amd64.ps1` - amd64 test script
- `scripts/test-arch-arm64.ps1` - arm64 test script
- `docs/task-9-multi-arch-testing-guide.md` - Complete guide

## Requirements

- **3.4**: Multi-architecture support (amd64, arm64)
- **12.5**: Multi-architecture testing

## Next Steps

After Task 9:
1. Task 10: CI/CD Integration
2. Update GitHub Actions
3. Configure multi-arch publishing
