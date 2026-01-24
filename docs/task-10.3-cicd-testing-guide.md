# Task 10.3: CI/CD Pipeline Testing Guide

## Overview

This guide provides instructions for testing the updated CI/CD pipeline that builds both Alpine and Debian images with multi-architecture support.

## Testing Objectives

1. ✅ Verify all workflow steps execute successfully
2. ✅ Verify Alpine images are built for both amd64 and arm64
3. ✅ Verify Debian images are built for both amd64 and arm64
4. ✅ Verify multi-arch manifests are created correctly
5. ✅ Verify images are pushed to GHCR with correct tags
6. ✅ Verify integration tests run on both Alpine and Debian images
7. ✅ Verify build time is within acceptable limits

## Prerequisites

- GitHub repository with updated workflow files
- GitHub Actions enabled
- GitHub Container Registry (GHCR) access configured
- Appropriate permissions to trigger workflows

## Testing Methods

### Method 1: Manual Workflow Dispatch (Recommended for Testing)

This method allows you to trigger the workflow manually without pushing code.

#### Steps:

1. **Navigate to Actions Tab**
   - Go to: `https://github.com/markd3ng/nginx-proxy-manager-unified/actions`
   - Click on "Build Unified Image" workflow

2. **Trigger Workflow**
   - Click "Run workflow" button
   - Select branch: `develop` (for testing) or `main` (for production)
   - Optional: Specify Nginx version (leave empty for latest)
   - Click "Run workflow"

3. **Monitor Execution**
   - Watch the workflow run in real-time
   - Check each job's status:
     - ✅ Resolve Versions
     - ✅ Build Alpine amd64
     - ✅ Build Alpine arm64
     - ✅ Build Debian amd64
     - ✅ Build Debian arm64
     - ✅ Create Alpine Multi-arch Manifest
     - ✅ Create Debian Multi-arch Manifest
     - ✅ Create Default Multi-arch Manifest
     - ✅ Integration Test (Alpine)
     - ✅ Integration Test (Debian)
     - ✅ Integration Test (Default)

4. **Verify Results**
   - All jobs should complete successfully (green checkmarks)
   - Check job logs for any warnings or errors
   - Verify build times are reasonable

### Method 2: Push to Branch

This method tests the workflow as it would run in normal development.

#### Steps:

1. **Create Test Branch**
   ```bash
   git checkout -b test/cicd-pipeline
   ```

2. **Make a Small Change**
   ```bash
   # Add a comment to trigger the workflow
   echo "# CI/CD test" >> docs/test-cicd.md
   git add docs/test-cicd.md
   git commit -m "test: trigger CI/CD pipeline test"
   ```

3. **Push to Remote**
   ```bash
   git push origin test/cicd-pipeline
   ```

4. **Monitor Workflow**
   - Go to Actions tab
   - Find the workflow run triggered by your push
   - Monitor execution as described in Method 1

### Method 3: Pull Request

This method tests the workflow in PR context (builds but doesn't push images).

#### Steps:

1. **Create Pull Request**
   - Create a PR from your test branch to `develop` or `main`
   - The workflow will trigger automatically

2. **Verify PR Checks**
   - All build jobs should complete
   - Images are built but NOT pushed (PR protection)
   - Tests run on locally built images

3. **Review Results**
   - Check PR status checks
   - Review workflow logs
   - Verify no errors occurred

## Validation Checklist

### Build Jobs

#### Alpine Build (amd64)
- [ ] Job starts successfully
- [ ] Checkout completes
- [ ] QEMU setup completes
- [ ] Buildx setup completes
- [ ] Login to GHCR succeeds (non-PR only)
- [ ] Docker metadata generation succeeds
- [ ] Build completes without errors
- [ ] Image is pushed with correct tags (non-PR only)
- [ ] Build cache is saved
- [ ] Build time < 30 minutes

#### Alpine Build (arm64)
- [ ] Job starts successfully
- [ ] All steps complete as in amd64
- [ ] Build time < 45 minutes (ARM builds are slower)

#### Debian Build (amd64)
- [ ] Job starts successfully
- [ ] Uses Dockerfile.debian-backup
- [ ] All steps complete successfully
- [ ] Build time < 30 minutes

#### Debian Build (arm64)
- [ ] Job starts successfully
- [ ] Uses Dockerfile.debian-backup
- [ ] All steps complete successfully
- [ ] Build time < 45 minutes

### Manifest Creation Jobs

#### Alpine Manifest
- [ ] Job starts after Alpine builds complete
- [ ] Login to GHCR succeeds
- [ ] Metadata generation succeeds
- [ ] Manifest includes both amd64 and arm64
- [ ] Tags are correct:
  - [ ] `{branch}-alpine`
  - [ ] `latest-alpine` (main branch only)
  - [ ] `v{version}-{build}-alpine`

#### Debian Manifest
- [ ] Job starts after Debian builds complete
- [ ] Login to GHCR succeeds
- [ ] Metadata generation succeeds
- [ ] Manifest includes both amd64 and arm64
- [ ] Tags are correct:
  - [ ] `{branch}-debian`
  - [ ] `latest-debian` (main branch only)
  - [ ] `v{version}-{build}-debian`

#### Default Manifest (Alpine)
- [ ] Job starts after Alpine builds complete
- [ ] Login to GHCR succeeds
- [ ] Metadata generation succeeds
- [ ] Manifest includes both amd64 and arm64
- [ ] Tags are correct:
  - [ ] `{branch}`
  - [ ] `latest` (main branch only)
  - [ ] `v{version}-{build}`

### Integration Test Jobs

#### Test Alpine
- [ ] Job starts after Alpine manifest creation
- [ ] Pulls correct Alpine image
- [ ] Container starts successfully
- [ ] All tests pass:
  - [ ] Container health check
  - [ ] Nginx binary verification
  - [ ] Nginx modules verification
  - [ ] Nginx configuration test
  - [ ] Web UI accessibility
  - [ ] API authentication
  - [ ] API functionality
  - [ ] Proxy creation
  - [ ] Container stability
- [ ] Test report is generated
- [ ] Artifacts are uploaded

#### Test Debian
- [ ] Job starts after Debian manifest creation
- [ ] Pulls correct Debian image
- [ ] All tests pass (same as Alpine)
- [ ] Test report is generated
- [ ] Artifacts are uploaded

#### Test Default
- [ ] Job starts after default manifest creation
- [ ] Pulls correct default image (Alpine)
- [ ] All tests pass
- [ ] Test report is generated
- [ ] Artifacts are uploaded

## Image Verification

After successful workflow completion, verify images in GHCR:

### Check Image Tags

1. **Navigate to GHCR**
   - Go to: `https://github.com/markd3ng/nginx-proxy-manager-unified/pkgs/container/nginx-proxy-manager-unified`

2. **Verify Alpine Tags**
   ```
   ✅ latest
   ✅ latest-alpine
   ✅ main-alpine (or develop-alpine)
   ✅ v{version}-{build}-alpine
   ✅ latest-alpine-amd64
   ✅ latest-alpine-arm64
   ```

3. **Verify Debian Tags**
   ```
   ✅ latest-debian
   ✅ main-debian (or develop-debian)
   ✅ v{version}-{build}-debian
   ✅ latest-debian-amd64
   ✅ latest-debian-arm64
   ```

### Pull and Test Images

#### Test Alpine Image
```bash
# Pull Alpine image
docker pull ghcr.io/markd3ng/nginx-proxy-manager-unified:latest-alpine

# Verify it's Alpine
docker run --rm ghcr.io/markd3ng/nginx-proxy-manager-unified:latest-alpine cat /etc/os-release | grep Alpine

# Check image size
docker images ghcr.io/markd3ng/nginx-proxy-manager-unified:latest-alpine

# Run basic test
docker run -d --name npm-alpine-test -p 8081:81 ghcr.io/markd3ng/nginx-proxy-manager-unified:latest-alpine
sleep 30
curl -f http://localhost:8081 || echo "FAIL"
docker stop npm-alpine-test
docker rm npm-alpine-test
```

#### Test Debian Image
```bash
# Pull Debian image
docker pull ghcr.io/markd3ng/nginx-proxy-manager-unified:latest-debian

# Verify it's Debian
docker run --rm ghcr.io/markd3ng/nginx-proxy-manager-unified:latest-debian cat /etc/os-release | grep Debian

# Check image size
docker images ghcr.io/markd3ng/nginx-proxy-manager-unified:latest-debian

# Run basic test
docker run -d --name npm-debian-test -p 8082:81 ghcr.io/markd3ng/nginx-proxy-manager-unified:latest-debian
sleep 30
curl -f http://localhost:8082 || echo "FAIL"
docker stop npm-debian-test
docker rm npm-debian-test
```

#### Compare Image Sizes
```bash
# List both images
docker images | grep nginx-proxy-manager-unified

# Expected results:
# Alpine: ~650MB
# Debian: ~800MB
# Size reduction: ~150MB (18-20%)
```

### Test Multi-Architecture Support

#### Test on AMD64
```bash
docker pull --platform linux/amd64 ghcr.io/markd3ng/nginx-proxy-manager-unified:latest-alpine
docker inspect ghcr.io/markd3ng/nginx-proxy-manager-unified:latest-alpine | grep Architecture
# Should show: "Architecture": "amd64"
```

#### Test on ARM64 (if available)
```bash
docker pull --platform linux/arm64 ghcr.io/markd3ng/nginx-proxy-manager-unified:latest-alpine
docker inspect ghcr.io/markd3ng/nginx-proxy-manager-unified:latest-alpine | grep Architecture
# Should show: "Architecture": "arm64"
```

## Performance Validation

### Build Time Limits

| Job | Expected Time | Maximum Time | Status |
|-----|--------------|--------------|--------|
| Resolve Versions | < 1 min | 2 min | ⏱️ |
| Build Alpine amd64 | 15-25 min | 30 min | ⏱️ |
| Build Alpine arm64 | 20-35 min | 45 min | ⏱️ |
| Build Debian amd64 | 15-25 min | 30 min | ⏱️ |
| Build Debian arm64 | 20-35 min | 45 min | ⏱️ |
| Create Manifests | < 2 min | 5 min | ⏱️ |
| Integration Tests | 5-10 min | 15 min | ⏱️ |
| **Total Pipeline** | **60-90 min** | **120 min** | ⏱️ |

### Build Time Comparison

Compare build times with previous Debian-only builds:

```
Previous (Debian only, amd64 only):
- Build: ~20 min
- Test: ~5 min
- Total: ~25 min

Current (Alpine + Debian, amd64 + arm64):
- Build Alpine: ~25 min × 2 = 50 min
- Build Debian: ~25 min × 2 = 50 min
- Manifests: ~5 min
- Tests: ~10 min × 3 = 30 min
- Total: ~135 min (parallel execution: ~60-90 min)

Increase: ~2-3x (acceptable for dual-base, multi-arch support)
```

## Troubleshooting

### Build Failures

#### Issue: Build timeout
**Symptoms**: Build job exceeds time limit
**Solutions**:
1. Check if GitHub Actions runners are slow
2. Verify build cache is working
3. Consider reducing parallel builds
4. Check for network issues downloading dependencies

#### Issue: QEMU setup fails
**Symptoms**: ARM64 build fails at QEMU setup
**Solutions**:
1. Verify `docker/setup-qemu-action@v3` is up to date
2. Check GitHub Actions runner compatibility
3. Try rebuilding without cache

#### Issue: Buildx fails
**Symptoms**: Multi-platform build fails
**Solutions**:
1. Verify `docker/setup-buildx-action@v3` is up to date
2. Check Docker version on runner
3. Verify platform syntax is correct

### Manifest Creation Failures

#### Issue: Manifest missing architectures
**Symptoms**: Manifest only includes one architecture
**Solutions**:
1. Verify both architecture builds completed successfully
2. Check image tags match exactly
3. Verify manifest creation command syntax

#### Issue: Tags not created
**Symptoms**: Expected tags missing in GHCR
**Solutions**:
1. Check metadata-action configuration
2. Verify branch conditions (e.g., `enable=${{ github.ref == 'refs/heads/main' }}`)
3. Check GHCR permissions

### Test Failures

#### Issue: Integration tests fail
**Symptoms**: Test job fails with errors
**Solutions**:
1. Check test logs for specific failures
2. Verify image was pulled correctly
3. Check if container started successfully
4. Review test expectations vs actual behavior

#### Issue: Tests timeout
**Symptoms**: Tests exceed time limit
**Solutions**:
1. Increase test timeout values
2. Check if container is slow to start
3. Verify network connectivity in test environment

## Success Criteria

The CI/CD pipeline is considered successful when:

- ✅ All build jobs complete without errors
- ✅ All manifest creation jobs complete without errors
- ✅ All integration test jobs pass
- ✅ Alpine images are available in GHCR with correct tags
- ✅ Debian images are available in GHCR with correct tags
- ✅ Multi-architecture support is verified
- ✅ Image sizes meet expectations (Alpine < Debian)
- ✅ Build time is within acceptable limits (< 120 min total)
- ✅ No security vulnerabilities introduced
- ✅ All tests pass on both Alpine and Debian images

## Post-Testing Actions

After successful testing:

1. **Document Results**
   - Record build times
   - Document any issues encountered
   - Note any optimizations made

2. **Update Documentation**
   - Update README with new image tags
   - Update deployment guides
   - Update troubleshooting guides

3. **Notify Team**
   - Announce successful pipeline update
   - Share test results
   - Provide migration guidance

4. **Monitor Production**
   - Watch for issues in production deployments
   - Monitor image pull statistics
   - Collect user feedback

## Rollback Plan

If critical issues are discovered:

1. **Immediate Actions**
   - Stop promoting Alpine as default
   - Update documentation to recommend Debian
   - Investigate root cause

2. **Rollback Steps**
   ```bash
   # Update workflow to make Debian default
   # Change merge job to depend on build-debian instead of build-alpine
   
   # Or disable Alpine builds temporarily
   # Comment out build-alpine and merge-alpine jobs
   ```

3. **Communication**
   - Notify users of the issue
   - Provide clear rollback instructions
   - Set timeline for fix

## References

- [GitHub Actions Documentation](https://docs.github.com/en/actions)
- [Docker Buildx Documentation](https://docs.docker.com/buildx/working-with-buildx/)
- [Multi-Platform Images](https://docs.docker.com/build/building/multi-platform/)
- [Alpine Migration Strategy](./alpine-migration-strategy-decision.md)
- [Image Tagging Strategy](./image-tagging-strategy.md)
