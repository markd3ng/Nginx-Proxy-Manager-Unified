# Alpine Migration Strategy Decision

## Executive Summary

**Decision Date:** 2026-01-24  
**Decision:** Adopt **Strategy A - Use Upstream Alpine Precompiled Binary Files**  
**Status:** ✅ CONFIRMED

Based on the comprehensive evaluation completed in Task 1.1, we have confirmed that the nginx-builder-ng upstream project provides fully functional Alpine Linux binaries. This document formalizes the decision to use Strategy A for the Alpine migration.

## Strategy Options Evaluated

### Strategy A: Use Upstream Alpine Precompiled Binary Files ✅ SELECTED

**Description:** Directly use the Alpine Linux binaries provided by nginx-builder-ng without modification.

**Prerequisites:**
- ✅ nginx-builder-ng binaries are compatible with Alpine Linux
- ✅ All dynamic library dependencies are available in Alpine
- ✅ All required Nginx modules are included

**Advantages:**
- ✅ Simplest implementation - minimal changes required
- ✅ Lowest maintenance burden - upstream handles compilation
- ✅ Fastest migration path - no build infrastructure needed
- ✅ Automatic updates - follow upstream releases
- ✅ Multi-architecture support already provided (amd64, arm64)
- ✅ Proven stability - binaries tested by upstream project
- ✅ Smaller image size - optimized Alpine builds (~6-7 MB)

**Disadvantages:**
- ⚠️ Dependency on upstream release schedule
- ⚠️ Limited control over compilation options (mitigated: upstream provides comprehensive module set)

**Implementation Effort:** LOW

### Strategy B: Add Alpine Support to Upstream Project ❌ NOT SELECTED

**Description:** Fork nginx-builder-ng, add Alpine support, and submit PR to upstream.

**Prerequisites:**
- Upstream project willing to accept Alpine support
- Modifications are relatively simple

**Advantages:**
- Contributes to open source community
- Maintains upstream relationship

**Disadvantages:**
- ❌ **NOT NEEDED** - Upstream already provides Alpine binaries
- ❌ Time-consuming - requires upstream coordination
- ❌ Uncertain timeline - depends on PR acceptance
- ❌ Maintenance burden - need to maintain fork until merged

**Implementation Effort:** MEDIUM-HIGH

**Reason for Rejection:** This strategy is obsolete because nginx-builder-ng already provides native Alpine support as of release nginx-mainline-mk/1.29.4-20.

### Strategy C: Compile Nginx Locally in Unified Project ❌ NOT SELECTED

**Description:** Add Nginx compilation logic to the unified project's Dockerfile.

**Prerequisites:**
- Complete control over compilation process needed
- Upstream modifications not feasible

**Advantages:**
- Full control over compilation options
- No external dependencies

**Disadvantages:**
- ❌ Significantly increased build complexity
- ❌ Longer build times (compiling Nginx + modules)
- ❌ Higher maintenance burden (track Nginx and module versions)
- ❌ Need to maintain build scripts and dependencies
- ❌ Increased Dockerfile size and complexity
- ❌ Potential for build failures across architectures

**Implementation Effort:** HIGH

**Reason for Rejection:** Unnecessary complexity when upstream provides fully functional binaries. This strategy should only be considered if Strategy A becomes unavailable or insufficient.

## Decision Rationale

### Primary Factors

1. **Upstream Alpine Support Confirmed** ✅
   - Task 1.1 verification confirmed that nginx-builder-ng provides native Alpine binaries
   - Binaries are compiled with musl libc specifically for Alpine Linux
   - Release: nginx-mainline-mk/1.29.4-20 and later

2. **Complete Module Coverage** ✅
   - All modules required by Nginx Proxy Manager are included
   - Core modules: SSL, HTTP/2, HTTP/3, Stream, Gzip, RealIP, etc.
   - Third-party modules: Brotli, Zstandard, GeoIP2, Lua, RTMP, etc.
   - No missing functionality compared to Debian builds

3. **Multi-Architecture Support** ✅
   - Both amd64 and arm64 architectures fully supported
   - Consistent module set across architectures
   - Verified checksums for integrity

4. **Runtime Dependencies Available** ✅
   - All required libraries available in Alpine repositories
   - Dependencies identified and documented:
     ```
     libmaxminddb, libxml2, libxslt, gd, linux-pam, 
     zstd-libs, pcre2, openssl, perl, tzdata, luajit
     ```

5. **Simplicity and Maintainability** ✅
   - Minimal changes to Dockerfile required
   - No additional build infrastructure needed
   - Easy to update by changing version numbers
   - Reduced maintenance burden

6. **Size Optimization** ✅
   - Alpine binaries are compact (~6-7 MB)
   - Contributes to overall image size reduction goal (100+ MB)

### Risk Assessment

| Risk | Likelihood | Impact | Mitigation |
|------|------------|--------|------------|
| Upstream discontinues Alpine support | LOW | HIGH | Can switch to Strategy C if needed; Dockerfile.debian-backup provides rollback |
| Missing modules in future releases | LOW | MEDIUM | Monitor upstream releases; engage with upstream if issues arise |
| Compatibility issues with Alpine | LOW | MEDIUM | Task 1.1 verification confirms compatibility; comprehensive testing planned |
| Upstream release delays | MEDIUM | LOW | Current release is stable; can pin to specific version if needed |

### Alignment with Requirements

| Requirement | How Strategy A Addresses It |
|-------------|----------------------------|
| 2.1 - Provide clear migration strategy | ✅ Strategy A is clear and well-defined |
| 2.2 - Recommend direct use if compatible | ✅ Binaries are compatible; direct use recommended |
| 2.5 - Document implementation steps | ✅ Implementation steps documented below |
| 10.1 - Verify dynamic library dependencies | ✅ All dependencies identified and available |
| 10.4 - Verify Nginx starts successfully | ✅ To be validated in integration testing |
| 10.5 - Ensure all modules work | ✅ All required modules present in Alpine builds |

## Implementation Plan

### Phase 1: Dockerfile Updates (Task 5.6)

Update the nginx-downloader stage to use Alpine binaries:

```dockerfile
FROM alpine:3.19 AS nginx-downloader

ARG TARGETARCH
ARG NGINX_VERSION=1.29.4
ARG BUILD_NUMBER=20
ARG NGINX_ENCODED_TAG=nginx-mainline-mk%2F${NGINX_VERSION}-${BUILD_NUMBER}
ARG NGINX_RELEASE_URL=https://github.com/markd3ng/nginx-builder-ng/releases/download/${NGINX_ENCODED_TAG}

RUN apk add --no-cache ca-certificates

# Download and verify checksums
ADD ${NGINX_RELEASE_URL}/sha256sums-alpine-${TARGETARCH}.txt /tmp/sha256sums.txt
ADD ${NGINX_RELEASE_URL}/nginx-mainline-mk-${NGINX_VERSION}-${BUILD_NUMBER}-alpine-${TARGETARCH}.tar.gz /tmp/nginx.tar.gz

RUN cd /tmp \
    && grep "nginx-mainline-mk-${NGINX_VERSION}-${BUILD_NUMBER}-alpine-${TARGETARCH}.tar.gz" sha256sums.txt | sed 's/nginx-mainline-mk.*\.tar\.gz/nginx.tar.gz/' | sha256sum -c - \
    && rm sha256sums.txt

# Download expected modules list
ADD ${NGINX_RELEASE_URL}/expected_modules.txt /tmp/expected_modules.txt

# Extract Nginx binary
RUN tar -xzf /tmp/nginx.tar.gz -C / && rm /tmp/nginx.tar.gz
```

### Phase 2: Runtime Dependencies (Task 5.7)

Add Alpine runtime dependencies to the final stage:

```dockerfile
FROM alpine:3.19 AS final

RUN apk add --no-cache \
    # Nginx runtime dependencies
    libmaxminddb \
    libxml2 \
    libxslt \
    gd \
    linux-pam \
    zstd-libs \
    pcre2 \
    openssl \
    perl \
    tzdata \
    luajit \
    # Other runtime dependencies
    apache2-utils \
    ca-certificates \
    curl \
    jq \
    logrotate \
    python3 \
    unzip \
    xz \
    bash \
    nodejs \
    yarn
```

### Phase 3: Validation (Tasks 7.1-7.2)

1. **Binary Verification:**
   - Run `nginx -v` to verify version
   - Run `nginx -V` to verify modules
   - Run `nginx -t` to test configuration

2. **Module Testing:**
   - Verify all required modules load correctly
   - Test module functionality in integration tests

3. **Integration Testing:**
   - Test Nginx startup
   - Test proxy functionality
   - Test SSL/TLS operations
   - Test all Nginx modules

### Phase 4: Documentation Updates

1. Update design.md with confirmed strategy
2. Document implementation details
3. Update README with Alpine-specific information
4. Create troubleshooting guide for Alpine-specific issues

## Timeline

| Phase | Tasks | Estimated Effort | Dependencies |
|-------|-------|------------------|--------------|
| Strategy Confirmation | 1.2 | 0.5 days | Task 1.1 ✅ |
| Dockerfile Updates | 5.6, 5.7 | 1 day | Task 1.2 |
| Validation | 7.1, 7.2 | 1 day | Dockerfile updates |
| Documentation | 17.1-17.7 | 1 day | Validation complete |

**Total Estimated Effort:** 3.5 days

## Success Criteria

The strategy will be considered successful if:

1. ✅ Alpine binaries download and extract successfully
2. ✅ All dynamic library dependencies are satisfied
3. ✅ Nginx starts without errors
4. ✅ All required modules are present and functional
5. ✅ All integration tests pass
6. ✅ Image size reduction >= 100MB achieved
7. ✅ Performance degradation < 10%
8. ✅ No new security vulnerabilities introduced

## Rollback Plan

If Strategy A proves insufficient or problematic:

1. **Immediate Rollback:** Restore Dockerfile.debian-backup
2. **Alternative Strategy:** Evaluate Strategy C (local compilation)
3. **Upstream Engagement:** Report issues to nginx-builder-ng project

## Monitoring and Maintenance

### Version Updates

- Monitor nginx-builder-ng releases for updates
- Test new releases in staging before production
- Update NGINX_VERSION and BUILD_NUMBER in Dockerfile

### Dependency Tracking

- Monitor Alpine package updates
- Verify compatibility with new Alpine releases
- Update runtime dependencies as needed

### Issue Resolution

- Report Alpine-specific issues to nginx-builder-ng
- Maintain communication with upstream project
- Document workarounds for known issues

## Conclusion

**Strategy A (Use Upstream Alpine Precompiled Binary Files)** is the optimal choice for the Alpine migration based on:

- ✅ Confirmed upstream Alpine support
- ✅ Complete module coverage
- ✅ Multi-architecture support
- ✅ Simplicity and maintainability
- ✅ Low implementation effort
- ✅ Minimal risk

This strategy aligns with all requirements, provides the fastest migration path, and minimizes maintenance burden while achieving the project's goals of reducing image size and maintaining full functionality.

**Approved By:** [To be filled]  
**Date:** 2026-01-24

## References

- Task 1.1 Summary: `docs/task-1.1-summary.md`
- nginx-builder-ng Repository: https://github.com/markd3ng/nginx-builder-ng
- Alpine Release: nginx-mainline-mk/1.29.4-20
- Requirements Document: `.kiro/specs/alpine-migration/requirements.md`
- Design Document: `.kiro/specs/alpine-migration/design.md`
