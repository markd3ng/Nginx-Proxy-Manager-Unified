# Task 3: Dockerfile Alpine Migration Summary

**Date**: 2026-01-24  
**Status**: ✅ Completed

## Overview

Successfully migrated the main Dockerfile from Debian (trixie-slim) to Alpine Linux (3.19) across all build stages. This migration is a critical step toward achieving the 100MB+ image size reduction goal.

## Changes Made

### 3.1 Backup Original Dockerfile ✅

- **Created**: `Dockerfile.debian-backup` - Complete backup of the original Debian-based Dockerfile
- **Updated**: `README.md` - Added backup information and rollback instructions
- **Purpose**: Enables quick rollback if critical issues are discovered

### 3.2 Stage 0: npm-source ✅

**Base Image Change**: `debian:trixie-slim` → `alpine:3.19`

**Package Manager Conversion**:
```dockerfile
# Before (Debian)
RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# After (Alpine)
RUN apk add --no-cache \
    git \
    ca-certificates
```

**Key Changes**:
- Replaced `apt-get` with `apk`
- Used `--no-cache` flag (Alpine best practice)
- Removed cleanup commands (not needed with `--no-cache`)
- All shell commands (git, sed) work identically on Alpine

### 3.3 Stage 1: node-builder ✅

**Base Image Change**: `node:25-slim` → `node:25-alpine`

**Package Manager Conversion**:
```dockerfile
# Before (Debian)
RUN apt-get update && apt-get install -y --no-install-recommends \
    python3 \
    make \
    g++ \
    && rm -rf /var/lib/apt/lists/*

# After (Alpine)
RUN apk add --no-cache \
    python3 \
    make \
    g++
```

**Key Changes**:
- Official Node.js Alpine image ensures musl libc compatibility
- Build tools (python3, make, g++) have same names in Alpine
- Native Node.js modules will be compiled against musl libc automatically

### 3.4 Stage 2: frontend-builder ✅

**Base Image Change**: `node:25-slim` → `node:25-alpine`

**Key Changes**:
- Simple base image change
- No package installations needed (yarn already included)
- Frontend build process unchanged

### 3.5 Stage 3: certbot-builder ✅

**Base Image Change**: `debian:trixie-slim` → `alpine:3.19`

**Package Mapping**:
| Debian Package | Alpine Package | Notes |
|----------------|----------------|-------|
| build-essential | gcc, musl-dev | Alpine uses separate packages |
| libaugeas0 | augeas-libs | Runtime library |
| libffi-dev | libffi-dev | Same name |
| libssl-dev | openssl-dev | Different naming convention |
| pkg-config | pkgconf | Alpine uses pkgconf |
| python3-venv | python3 | venv included in Alpine's python3 |

**Key Changes**:
```dockerfile
# Before (Debian)
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    ca-certificates \
    curl \
    libaugeas0 \
    libffi-dev \
    libssl-dev \
    openssl \
    pkg-config \
    python3 \
    python3-dev \
    python3-venv \
    && rm -rf /var/lib/apt/lists/*

# Rust installation (same for both)
RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y

# After (Alpine)
RUN apk add --no-cache \
    ca-certificates \
    curl \
    augeas-libs \
    libffi-dev \
    openssl-dev \
    openssl \
    pkgconf \
    python3 \
    python3-dev \
    py3-pip \
    gcc \
    musl-dev \
    cargo \
    rust
```

**Important Notes**:
- Alpine includes `cargo` and `rust` packages (no need for rustup installer)
- Added `py3-pip` explicitly (best practice for Alpine)
- Certbot installation process remains identical

### 3.6 Stage 4: nginx-downloader ✅

**Base Image Change**: `debian:trixie-slim` → `alpine:3.19`

**Critical Changes for Alpine Binary Support**:
```dockerfile
# Before (Debian binaries)
ARG NGINX_RELEASE_URL="https://github.com/markd3ng/nginx-builder-ng/releases/download/${NGINX_ENCODED_TAG}"
ADD ${NGINX_RELEASE_URL}/sha256sums-${TARGETARCH}.txt /tmp/sha256sums.txt
ADD ${NGINX_RELEASE_URL}/nginx-mainline-mk-${NGINX_VERSION}-linux-${TARGETARCH}.tar.gz /tmp/nginx.tar.gz

# After (Alpine binaries)
ARG NGINX_RELEASE_URL="https://github.com/markd3ng/nginx-builder-ng/releases/download/${NGINX_ENCODED_TAG}"
ADD ${NGINX_RELEASE_URL}/sha256sums-alpine-${TARGETARCH}.txt /tmp/sha256sums.txt
ADD ${NGINX_RELEASE_URL}/nginx-mainline-mk-${NGINX_VERSION}-${BUILD_NUMBER}-alpine-${TARGETARCH}.tar.gz /tmp/nginx.tar.gz
```

**Key Changes**:
- Added `BUILD_NUMBER` ARG for versioning
- Changed checksum file: `sha256sums-${TARGETARCH}.txt` → `sha256sums-alpine-${TARGETARCH}.txt`
- Changed tarball name: `linux-${TARGETARCH}` → `${BUILD_NUMBER}-alpine-${TARGETARCH}`
- Updated checksum verification to match new filename pattern

**Strategy Confirmation**: Using Strategy A (upstream Alpine precompiled binaries) as confirmed in Task 1.1

### 3.7 Final Stage ✅

**Base Image Change**: `debian:trixie-slim` → `alpine:3.19`

**Runtime Dependencies Mapping**:
| Debian Package | Alpine Package | Notes |
|----------------|----------------|-------|
| apache2-utils | apache2-utils | Same name |
| ca-certificates | ca-certificates | Same name |
| curl | curl | Same name |
| jq | jq | Same name |
| libmaxminddb0 | libmaxminddb | Runtime library |
| libxml2 | libxml2 | Same name |
| libxslt1.1 | libxslt | Runtime library |
| libgd3 | gd | Runtime library |
| libpam0g | linux-pam | Different naming |
| libzstd1 | zstd-libs | Runtime library |
| libpcre2-8-0 | pcre2 | Runtime library |
| logrotate | logrotate | Same name |
| openssl | openssl | Same name |
| python3 | python3 | Same name |
| python3-venv | (removed) | Included in python3 |
| tzdata | tzdata | Same name |
| unzip | unzip | Same name |
| xz-utils | xz | Different naming |
| bash | bash | Same name |

**Additional Alpine Packages**:
- `perl` - Required by Nginx
- `luajit` - Required for Lua modules
- `nodejs` - Installed via apk instead of tarball
- `yarn` - Installed via apk instead of tarball

**Major Changes**:

1. **Package Installation**:
```dockerfile
# Before (Debian)
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
    [packages] \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# After (Alpine)
RUN apk add --no-cache \
    [packages] \
    && rm -rf /var/cache/apk/*
```

2. **Node.js and Yarn Installation**:
```dockerfile
# Before (Debian) - Tarball installation
ARG NODE_VERSION=v22.13.1
ARG YARN_VERSION=1.22.22
RUN curl -fsSL https://nodejs.org/dist/${NODE_VERSION}/node-${NODE_VERSION}-linux-x64.tar.xz \
    | tar -xJ -C /usr/local --strip-components=1 --no-same-owner \
    && curl -fsSL https://yarnpkg.com/downloads/${YARN_VERSION}/yarn-v${YARN_VERSION}.tar.gz \
    | tar -xz -C /opt \
    && ln -sf /opt/yarn-v${YARN_VERSION}/bin/yarn /usr/local/bin/yarn

# After (Alpine) - Package manager installation
RUN apk add --no-cache \
    nodejs \
    yarn
```

3. **User Creation**:
```dockerfile
# Before (Debian)
RUN groupadd -g 1000 npm \
    && useradd -u 1000 -g npm -d /home/npm -m npm

# After (Alpine)
RUN addgroup -g 1000 npm \
    && adduser -u 1000 -G npm -h /home/npm -D npm
```

4. **ldconfig Path**:
```dockerfile
# Before (Debian)
RUN ldconfig

# After (Alpine)
RUN ldconfig /usr/local/lib/
```

5. **Environment Variables**:
- Removed `DEBIAN_FRONTEND=noninteractive` (not needed in Alpine)

## Verification Checklist

### ✅ Completed Changes

- [x] All base images changed to Alpine equivalents
- [x] All apt-get commands converted to apk
- [x] All package names mapped correctly
- [x] Node.js/Yarn installation simplified (using apk)
- [x] User creation commands updated for Alpine
- [x] Nginx binary URLs updated for Alpine binaries
- [x] Runtime dependencies correctly mapped
- [x] Build dependencies correctly mapped
- [x] Certbot dependencies correctly mapped
- [x] Original Dockerfile backed up
- [x] README updated with backup information

### 🔄 Next Steps (Task 4)

The next task (Task 4: Checkpoint - Verify Dockerfile Migration) will:
1. Attempt to build the Alpine image
2. Verify all stages complete successfully
3. Check for any build errors
4. Validate basic container functionality

## Key Differences: Debian vs Alpine

### Package Management
- **Debian**: `apt-get update && apt-get install -y --no-install-recommends`
- **Alpine**: `apk add --no-cache`

### Package Naming Conventions
- **Debian**: Often includes version numbers (e.g., `libssl3`, `libgd3`)
- **Alpine**: Usually simpler names (e.g., `openssl`, `gd`)

### User Management
- **Debian**: `useradd`, `groupadd`
- **Alpine**: `adduser`, `addgroup`

### C Library
- **Debian**: glibc
- **Alpine**: musl libc (requires recompilation of native modules)

### Default Shell
- **Debian**: bash
- **Alpine**: ash (but bash can be installed)

## Risk Mitigation

1. **Backup Created**: Original Dockerfile preserved as `Dockerfile.debian-backup`
2. **Rollback Instructions**: Added to README.md
3. **Incremental Testing**: Next task will verify build before proceeding
4. **Strategy Validated**: Task 1.1 confirmed Alpine binaries are available and compatible

## Expected Benefits

Once verified and deployed:
- **Image Size Reduction**: Expected 100-150MB reduction (from ~600-800MB to ~500-650MB)
- **Faster Pulls**: Smaller base image means faster container deployment
- **Security**: Alpine's minimal attack surface
- **Maintenance**: Simpler package management with apk

## References

- **Requirements**: 3.1, 3.2, 4.1, 4.2, 5.1, 6.1, 7.1-7.5, 8.1-8.4, 9.1-9.3, 10.1, 14.1
- **Design Document**: Section on Dockerfile Migration
- **Package Mappings**: `scripts/package-mappings.json`
- **Strategy Decision**: `docs/alpine-migration-strategy-decision.md`
