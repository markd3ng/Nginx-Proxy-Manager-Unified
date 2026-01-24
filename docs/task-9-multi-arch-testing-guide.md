# Task 9: Multi-Architecture Testing Guide

## Overview

This guide covers Task 9 of the Alpine Linux migration: Multi-Architecture Testing. The goal is to build and test the Alpine-based Docker image for both amd64 and arm64 architectures to ensure full compatibility across platforms.

## Requirements Validated

- **Requirement 3.4**: Multi-architecture support (amd64 and arm64)
- **Requirement 12.5**: Multi-architecture testing

## Test Scripts

### Main Script

**`scripts/test-multi-arch.ps1`** - Master multi-architecture testing script

**Parameters:**
- `-Architecture`: Which architecture(s) to test ("amd64", "arm64", or "all")
- `-ImageTag`: Base image tag to use (default: "npm-unified:alpine-multiarch-test")
- `-SkipBuild`: Skip building and use existing images
- `-QuickTest`: Run quick tests only (faster, less comprehensive)

**Usage:**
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

### Architecture-Specific Scripts

**`scripts/test-arch-amd64.ps1`** - Test amd64 architecture only (Task 9.1)

**Usage:**
```powershell
# Full test
.\scripts\test-arch-amd64.ps1

# Quick test
.\scripts\test-arch-amd64.ps1 -QuickTest
```

**`scripts/test-arch-arm64.ps1`** - Test arm64 architecture only (Task 9.2)

**Usage:**
```powershell
# Full test
.\scripts\test-arch-arm64.ps1

# Quick test
.\scripts\test-arch-arm64.ps1 -QuickTest
```

## Test Modes

### Quick Test Mode

Quick tests provide fast validation with minimal overhead:

1. **Architecture Verification**: Confirms image is built for correct architecture
2. **Container Start**: Verifies container starts successfully
3. **Container Stability**: Checks container remains running
4. **Nginx Binary**: Tests nginx binary functionality

**Recommended for:**
- Rapid iteration during development
- CI/CD pipelines with time constraints
- Initial validation before full testing

### Full Test Mode

Full tests run the complete core functionality test suite:

1. **Architecture Verification**: Confirms correct architecture
2. **Nginx Binary Tests**: Version, modules, configuration validation
3. **Certbot Tests**: Installation and functionality
4. **s6-overlay Tests**: Service management and stability
5. **Integration Tests**: Proxy, SSL, API functionality

**Recommended for:**
- Final validation before release
- Comprehensive compatibility verification
- Regression testing

## Prerequisites

### Docker Buildx

Multi-architecture builds require Docker Buildx:

```powershell
# Check if buildx is available
docker buildx version

# Create a new builder instance (if needed)
docker buildx create --name multiarch-builder --use

# Verify builder supports required platforms
docker buildx inspect --bootstrap
```

### QEMU (for cross-platform builds)

If building for a different architecture than your host:

```powershell
# Install QEMU binfmt support (Linux)
docker run --privileged --rm tonistiigi/binfmt --install all

# Verify QEMU is available
docker run --rm --privileged multiarch/qemu-user-static --reset -p yes
```

**Note:** On Windows/Mac with Docker Desktop, QEMU support is typically included.

## Test Process

### Task 9.1: Build and Test amd64 Architecture

1. **Build amd64 image:**
   ```powershell
   docker buildx build --platform linux/amd64 --tag npm-unified:alpine-amd64-test --load .
   ```

2. **Run tests:**
   ```powershell
   .\scripts\test-arch-amd64.ps1
   ```

3. **Verify results:**
   - Image architecture matches amd64
   - All functional tests pass
   - No critical errors in logs

### Task 9.2: Build and Test arm64 Architecture

1. **Build arm64 image:**
   ```powershell
   docker buildx build --platform linux/arm64 --tag npm-unified:alpine-arm64-test --load .
   ```

2. **Run tests:**
   ```powershell
   .\scripts\test-arch-arm64.ps1
   ```

3. **Verify results:**
   - Image architecture matches arm64
   - All functional tests pass
   - No critical errors in logs

### Combined Testing

Test both architectures in one run:

```powershell
.\scripts\test-multi-arch.ps1 -Architecture all
```

## Expected Results

### Success Criteria

For each architecture:

✓ Image builds successfully  
✓ Image architecture verified  
✓ Container starts without errors  
✓ Container remains stable  
✓ Nginx binary works correctly  
✓ All functional tests pass (full mode)  

### Test Output

**Quick Test Mode:**
```
========================================
Task 9: Multi-Architecture Testing
========================================

Architectures to test: amd64, arm64
Quick test mode: True

========================================
Testing Architecture: amd64
========================================

Building amd64 image...
  Image tag: npm-unified:alpine-multiarch-test-amd64
  Platform: linux/amd64

✓ Image built successfully
  Build time: 245.67 seconds

Verifying image architecture...
✓ Image architecture verified: amd64

Running quick functional tests...

  [1/3] Starting container...
  ✓ Container started
  [2/3] Checking container status...
  ✓ Container is running
  [3/3] Testing nginx binary...
  ✓ Nginx binary works

✓✓✓ Architecture amd64: ALL TESTS PASSED ✓✓✓

[... similar output for arm64 ...]

========================================
Multi-Architecture Test Summary
========================================

Architecture: amd64
  Tests Passed: 4
  Tests Failed: 0
  Build Time: 245.67s

Architecture: arm64
  Tests Passed: 4
  Tests Failed: 0
  Build Time: 312.45s

Total Architectures Tested: 2
Architectures Passed: 2
Architectures Failed: 0

✓✓✓ ALL MULTI-ARCHITECTURE TESTS PASSED ✓✓✓
```

## Troubleshooting

### Build Failures

**Issue:** Build fails for specific architecture

**Solutions:**
1. Check Docker Buildx is properly configured
2. Verify QEMU support for cross-platform builds
3. Check build logs for architecture-specific errors
4. Ensure base images support target architecture

### Architecture Mismatch

**Issue:** Built image has wrong architecture

**Solutions:**
1. Verify `--platform` flag is correct
2. Check Docker Buildx builder supports target platform
3. Use `docker inspect` to verify image architecture
4. Rebuild with explicit platform specification

### Container Start Failures

**Issue:** Container fails to start on specific architecture

**Solutions:**
1. Check container logs: `docker logs <container>`
2. Verify all dependencies are architecture-compatible
3. Test nginx binary: `docker run --rm <image> nginx -t`
4. Check for architecture-specific library issues

### Cross-Platform Build Performance

**Issue:** arm64 builds are very slow on amd64 host

**Expected:** Cross-platform builds using QEMU emulation are slower (2-5x)

**Solutions:**
1. Use native hardware when possible
2. Enable BuildKit caching
3. Use quick test mode for faster iteration
4. Consider cloud-based multi-arch builders

## Performance Expectations

### Build Times

**Native builds (same architecture as host):**
- amd64 on amd64 host: ~4-6 minutes
- arm64 on arm64 host: ~4-6 minutes

**Cross-platform builds (QEMU emulation):**
- arm64 on amd64 host: ~10-20 minutes
- amd64 on arm64 host: ~10-20 minutes

### Test Times

**Quick test mode:**
- Per architecture: ~30-60 seconds
- Both architectures: ~1-2 minutes

**Full test mode:**
- Per architecture: ~3-5 minutes
- Both architectures: ~6-10 minutes

## CI/CD Integration

### GitHub Actions Example

```yaml
name: Multi-Architecture Build and Test

on: [push, pull_request]

jobs:
  test-amd64:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Set up Docker Buildx
        uses: docker/setup-buildx-action@v2
      
      - name: Build amd64 image
        run: |
          docker buildx build \
            --platform linux/amd64 \
            --tag npm-unified:alpine-amd64-test \
            --load \
            .
      
      - name: Test amd64 image
        run: ./scripts/test-arch-amd64.ps1 -SkipBuild -QuickTest

  test-arm64:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Set up QEMU
        uses: docker/setup-qemu-action@v2
      
      - name: Set up Docker Buildx
        uses: docker/setup-buildx-action@v2
      
      - name: Build arm64 image
        run: |
          docker buildx build \
            --platform linux/arm64 \
            --tag npm-unified:alpine-arm64-test \
            --load \
            .
      
      - name: Test arm64 image
        run: ./scripts/test-arch-arm64.ps1 -SkipBuild -QuickTest
```

## Next Steps

After completing Task 9:

1. **Task 10**: Integrate multi-arch builds into CI/CD pipeline
2. **Update GitHub Actions**: Add multi-arch build workflows
3. **Configure Image Tags**: Set up proper tagging for multi-arch images
4. **Test CI/CD Pipeline**: Verify automated builds work correctly

## References

- [Docker Buildx Documentation](https://docs.docker.com/buildx/working-with-buildx/)
- [Multi-platform Images](https://docs.docker.com/build/building/multi-platform/)
- [QEMU User Emulation](https://www.qemu.org/docs/master/user/main.html)
- Task 5: Core Functionality Tests (baseline for multi-arch testing)
- Requirements 3.4, 12.5 in requirements.md
