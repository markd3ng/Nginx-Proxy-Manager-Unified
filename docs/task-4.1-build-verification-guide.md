# Task 4.1: Alpine Image Build Verification Guide

## Overview

This document provides instructions for building and verifying the Alpine-based Docker image for Nginx Proxy Manager Unified.

## Prerequisites

- Docker installed and running
- At least 4GB of free disk space
- Internet connection for downloading dependencies

## Build Configuration

The following build arguments are required:

| Argument | Value | Description |
|----------|-------|-------------|
| `NGINX_VERSION` | `1.29.4` | Nginx version from nginx-builder-ng |
| `BUILD_NUMBER` | `20` | Build number from nginx-builder-ng |
| `NGINX_ENCODED_TAG` | `nginx-mainline-mk%2F1.29.4-20` | URL-encoded release tag |
| `NPM_VERSION` | `v2.13.6` | NPM source version to clone |
| `BUILD_VERSION` | `2.13.6` | Application version |
| `BUILD_COMMIT` | `<git-sha>` | Current git commit hash |
| `BUILD_DATE` | `<timestamp>` | Build timestamp |

## Build Command

### Windows (PowerShell)

```powershell
# Navigate to project root
cd nginx-proxy-manager-unified

# Run the build script
.\scripts\build-alpine-test.ps1
```

### Linux/macOS (Bash)

```bash
# Navigate to project root
cd nginx-proxy-manager-unified

# Set build arguments
NGINX_VERSION="1.29.4"
BUILD_NUMBER="20"
NGINX_ENCODED_TAG="nginx-mainline-mk%2F${NGINX_VERSION}-${BUILD_NUMBER}"
NPM_VERSION="v2.13.6"
BUILD_VERSION="2.13.6"
BUILD_COMMIT=$(git rev-parse HEAD)
BUILD_DATE=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

# Build the image
docker build \
  --build-arg NGINX_VERSION=${NGINX_VERSION} \
  --build-arg BUILD_NUMBER=${BUILD_NUMBER} \
  --build-arg NGINX_ENCODED_TAG=${NGINX_ENCODED_TAG} \
  --build-arg NPM_VERSION=${NPM_VERSION} \
  --build-arg BUILD_VERSION=${BUILD_VERSION} \
  --build-arg BUILD_COMMIT=${BUILD_COMMIT} \
  --build-arg BUILD_DATE=${BUILD_DATE} \
  --tag npm-unified:alpine-test \
  .
```

## Build Stages Verification

The build should complete the following stages successfully:

### Stage 0: npm-source (Alpine 3.19)
- ✅ Installs git and ca-certificates
- ✅ Clones NPM source code (v2.13.6)
- ✅ Applies bug fixes to nginx.js

**Expected Output:**
```
[npm-source 1/3] FROM docker.io/library/alpine:3.19
[npm-source 2/3] RUN apk add --no-cache git ca-certificates
[npm-source 3/3] RUN git clone --depth 1 --branch v2.13.6 ...
```

### Stage 1: node-builder (Node 25 Alpine)
- ✅ Installs build tools (python3, make, g++)
- ✅ Installs Node.js dependencies
- ✅ Compiles native modules for musl libc
- ✅ Prunes to production dependencies

**Expected Output:**
```
[node-builder 1/4] FROM docker.io/library/node:25-alpine
[node-builder 2/4] RUN apk add --no-cache python3 make g++
[node-builder 3/4] RUN yarn install --frozen-lockfile
[node-builder 4/4] RUN yarn install --production
```

### Stage 2: frontend-builder (Node 25 Alpine)
- ✅ Installs frontend dependencies
- ✅ Compiles locales
- ✅ Builds frontend assets

**Expected Output:**
```
[frontend-builder 1/3] FROM docker.io/library/node:25-alpine
[frontend-builder 2/3] RUN yarn install --frozen-lockfile
[frontend-builder 3/3] RUN yarn locale-compile && yarn build
```

### Stage 3: certbot-builder (Alpine 3.19)
- ✅ Installs Python 3 and pip
- ✅ Installs Rust/Cargo for cryptography
- ✅ Creates Python venv
- ✅ Installs Certbot and dependencies
- ✅ Cleans up Python cache

**Expected Output:**
```
[certbot-builder 1/2] FROM docker.io/library/alpine:3.19
[certbot-builder 2/2] RUN apk add --no-cache python3 python3-dev py3-pip gcc musl-dev ...
```

### Stage 4: nginx-downloader (Alpine 3.19)
- ✅ Downloads Nginx Alpine tarball (amd64 or arm64)
- ✅ Downloads and verifies SHA256 checksum
- ✅ Downloads expected_modules.txt

**Expected Output:**
```
[nginx-downloader 1/4] FROM docker.io/library/alpine:3.19
[nginx-downloader 2/4] RUN apk add --no-cache ca-certificates
[nginx-downloader 3/4] ADD https://github.com/markd3ng/nginx-builder-ng/releases/download/...
[nginx-downloader 4/4] RUN cd /tmp && grep "nginx-mainline-mk-1.29.4-20-alpine-amd64.tar.gz" ...
```

### Stage 5: testca
- ✅ Copies test CA certificate

**Expected Output:**
```
[testca 1/1] FROM docker.io/nginxproxymanager/testca
```

### Final Stage: Production Image (Alpine 3.19)
- ✅ Installs runtime dependencies
- ✅ Creates npm user/group
- ✅ Extracts Nginx binary
- ✅ Copies Certbot venv
- ✅ Installs s6-overlay
- ✅ Copies application files
- ✅ Sets up directory structure
- ✅ Runs smoke test (nginx -t)

**Expected Output:**
```
[final 1/15] FROM docker.io/library/alpine:3.19
[final 2/15] RUN apk add --no-cache apache2-utils ca-certificates curl ...
[final 3/15] RUN addgroup -g 1000 npm && adduser -u 1000 -G npm ...
...
[final 15/15] RUN nginx -t && openresty -V
```

## Build Success Indicators

### 1. All Stages Complete
All build stages should complete without errors:
```
=> [npm-source 3/3] RUN git clone ...                                    DONE
=> [node-builder 4/4] RUN yarn install --production ...                  DONE
=> [frontend-builder 3/3] RUN yarn locale-compile && yarn build          DONE
=> [certbot-builder 2/2] RUN apk add --no-cache ...                      DONE
=> [nginx-downloader 4/4] RUN cd /tmp && grep ...                        DONE
=> [testca 1/1] FROM docker.io/nginxproxymanager/testca                  DONE
=> [final 15/15] RUN nginx -t && openresty -V                            DONE
```

### 2. Nginx Configuration Test Passes
The final stage should show:
```
nginx: the configuration file /etc/nginx/nginx.conf syntax is ok
nginx: configuration file /etc/nginx/nginx.conf test is successful
```

### 3. Image Created Successfully
```
=> => naming to docker.io/library/npm-unified:alpine-test                DONE
```

### 4. Image Size
Check the final image size:
```bash
docker images npm-unified:alpine-test
```

Expected size: **~200-300 MB** (significantly smaller than Debian-based image)

## Common Build Errors and Solutions

### Error: Failed to download Nginx tarball

**Symptom:**
```
ERROR: failed to solve: failed to fetch https://github.com/markd3ng/nginx-builder-ng/releases/download/...
```

**Solution:**
- Check internet connection
- Verify NGINX_VERSION and BUILD_NUMBER are correct
- Verify the release exists at: https://github.com/markd3ng/nginx-builder-ng/releases

### Error: SHA256 checksum mismatch

**Symptom:**
```
sha256sum: WARNING: 1 computed checksum did NOT match
```

**Solution:**
- The tarball may be corrupted
- Try rebuilding with `--no-cache` flag
- Verify the checksum file matches the tarball

### Error: Certbot installation fails

**Symptom:**
```
ERROR: Could not build wheels for cryptography
```

**Solution:**
- Ensure Rust/Cargo are installed in certbot-builder stage
- Check that all build dependencies are present (gcc, musl-dev, libffi-dev, openssl-dev)

### Error: Node native modules fail to compile

**Symptom:**
```
error: command failed: node-gyp rebuild
```

**Solution:**
- Ensure build tools are installed (python3, make, g++)
- Verify using node:25-alpine base image
- Check that linux-headers are available if needed

### Error: Nginx test fails

**Symptom:**
```
nginx: [emerg] open() "/etc/nginx/nginx.conf" failed
```

**Solution:**
- Verify Nginx tarball extracted correctly
- Check that all Nginx directories are created
- Ensure nginx.conf is copied from rootfs

## Build Log Analysis

### Key Checkpoints

1. **Package Installation**: Verify all apk packages install successfully
2. **Nginx Download**: Confirm tarball downloads and checksum verifies
3. **Certbot Build**: Ensure Python venv creates and Certbot installs
4. **Node Modules**: Verify yarn install completes without errors
5. **Frontend Build**: Confirm frontend assets compile
6. **Nginx Test**: Verify `nginx -t` passes in final stage

### Log Patterns to Watch For

**Success Patterns:**
- `DONE` after each stage
- `nginx: configuration file /etc/nginx/nginx.conf test is successful`
- `=> => naming to docker.io/library/npm-unified:alpine-test`

**Warning Patterns (acceptable):**
- `npm WARN` messages (usually safe to ignore)
- `yarn install` warnings about optional dependencies

**Error Patterns (must fix):**
- `ERROR: failed to solve`
- `error: command failed`
- `nginx: [emerg]`
- `sha256sum: WARNING: ... did NOT match`

## Next Steps

After successful build, proceed to **Task 4.2: Verify Image Basic Functionality**

## Build Time Expectations

| Stage | Expected Time |
|-------|---------------|
| npm-source | 30-60 seconds |
| node-builder | 3-5 minutes |
| frontend-builder | 2-4 minutes |
| certbot-builder | 2-3 minutes |
| nginx-downloader | 10-30 seconds |
| final | 1-2 minutes |
| **Total** | **8-15 minutes** |

*Note: Times may vary based on network speed and system resources*

## Verification Checklist

- [ ] All build stages completed successfully
- [ ] No error messages in build log
- [ ] Nginx configuration test passed
- [ ] Image created with tag `npm-unified:alpine-test`
- [ ] Image size is reasonable (~200-300 MB)
- [ ] Build completed in reasonable time (<20 minutes)

## Build Artifacts

After successful build, the following should be available:

1. **Docker Image**: `npm-unified:alpine-test`
2. **Build Layers**: Cached in Docker build cache
3. **Build Log**: Console output (save for reference)

## Troubleshooting

If the build fails:

1. **Check Docker**: Ensure Docker is running and has sufficient resources
2. **Check Network**: Verify internet connectivity
3. **Check Disk Space**: Ensure at least 4GB free space
4. **Review Logs**: Examine build output for specific error messages
5. **Clean Build**: Try with `--no-cache` flag
6. **Check Dependencies**: Verify all external resources are accessible

## References

- Dockerfile: `nginx-proxy-manager-unified/Dockerfile`
- Build Script: `nginx-proxy-manager-unified/scripts/build-alpine-test.ps1`
- Package Mappings: `nginx-proxy-manager-unified/scripts/package-mappings.json`
- Design Document: `nginx-proxy-manager-unified/.kiro/specs/alpine-migration/design.md`
