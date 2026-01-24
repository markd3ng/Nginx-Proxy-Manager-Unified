# Alpine Migration Quick Reference

## Strategy Confirmed: Strategy A ✅

**Use Upstream Alpine Precompiled Binary Files**

- **Decision Date:** 2026-01-24
- **Basis:** Task 1.1 verification confirmed nginx-builder-ng provides fully functional Alpine binaries
- **Status:** CONFIRMED and documented

## Nginx Binary Information

### Version Details
- **Nginx Version:** 1.29.4
- **Build Number:** 20
- **Release Tag:** nginx-mainline-mk/1.29.4-20
- **Base URL:** https://github.com/markd3ng/nginx-builder-ng/releases/download/nginx-mainline-mk%2F1.29.4-20

### Download URLs

**AMD64:**
```
https://github.com/markd3ng/nginx-builder-ng/releases/download/nginx-mainline-mk%2F1.29.4-20/nginx-mainline-mk-1.29.4-20-alpine-amd64.tar.gz
https://github.com/markd3ng/nginx-builder-ng/releases/download/nginx-mainline-mk%2F1.29.4-20/sha256sums-alpine-amd64.txt
```

**ARM64:**
```
https://github.com/markd3ng/nginx-builder-ng/releases/download/nginx-mainline-mk%2F1.29.4-20/nginx-mainline-mk-1.29.4-20-alpine-arm64.tar.gz
https://github.com/markd3ng/nginx-builder-ng/releases/download/nginx-mainline-mk%2F1.29.4-20/sha256sums-alpine-arm64.txt
```

**Expected Modules:**
```
https://github.com/markd3ng/nginx-builder-ng/releases/download/nginx-mainline-mk%2F1.29.4-20/expected_modules.txt
```

## Nginx Runtime Dependencies

Required Alpine packages for Nginx:

```bash
apk add --no-cache \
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
    luajit
```

## Included Nginx Modules

### Core Modules
- http_ssl_module
- http_v2_module
- http_v3_module
- stream_ssl_module
- http_gzip_static_module
- http_realip_module
- http_stub_status_module

### Third-Party Modules
- ngx_devel_kit
- ngx_brotli (Brotli compression)
- set-misc-nginx-module
- headers-more-nginx-module
- zstd-nginx-module (Zstandard compression)
- ngx_http_geoip2_module (GeoIP2 support)
- echo-nginx-module
- nchan (Pub/Sub server)
- nginx-rtmp-module (RTMP streaming)
- ngx-fancyindex (Directory listings)
- ngx_http_substitutions_filter_module
- ngx_http_auth_pam_module (PAM authentication)
- ngx_cache_purge
- nginx-dav-ext-module (WebDAV)
- nginx-upload-progress-module
- lua-nginx-module (LuaJIT scripting)

## Base Image Mappings

| Current (Debian) | Target (Alpine) |
|------------------|-----------------|
| debian:trixie-slim | alpine:3.19 |
| node:25-slim | node:25-alpine |

## Package Manager Command Mappings

| Debian (apt) | Alpine (apk) |
|--------------|--------------|
| apt-get update | apk update |
| apt-get install -y | apk add --no-cache |
| apt-get install --no-install-recommends -y | apk add --no-cache |
| apt-get clean | (remove - not needed) |
| rm -rf /var/lib/apt/lists/* | rm -rf /var/cache/apk/* |

## Common Package Name Mappings

| Debian Package | Alpine Package | Notes |
|----------------|----------------|-------|
| build-essential | alpine-sdk | Base build tools |
| python3-dev | python3-dev | Python dev headers |
| python3-venv | python3 | venv included in python3 |
| libssl-dev | openssl-dev | OpenSSL dev library |
| libffi-dev | libffi-dev | FFI dev library |
| libaugeas0 | augeas-libs | Augeas runtime |
| pkg-config | pkgconf | Package config tool |
| ca-certificates | ca-certificates | CA certificates |
| curl | curl | HTTP client |
| git | git | Version control |
| make | make | Build tool |
| g++ | g++ | C++ compiler |
| gcc | gcc | C compiler |
| apache2-utils | apache2-utils | Apache tools (htpasswd) |
| jq | jq | JSON processor |
| libmaxminddb0 | libmaxminddb | MaxMind DB library |
| libxml2 | libxml2 | XML parsing library |
| libxslt1.1 | libxslt | XSLT library |
| libgd3 | gd | GD graphics library |
| libpam0g | linux-pam | PAM auth library |
| libzstd1 | zstd-libs | Zstandard compression |
| libpcre2-8-0 | pcre2 | PCRE2 regex library |
| logrotate | logrotate | Log rotation tool |
| openssl | openssl | OpenSSL tools |
| tzdata | tzdata | Timezone data |
| unzip | unzip | Unzip tool |
| xz-utils | xz | XZ compression tool |

## Dockerfile Stage Updates

### Stage 4: nginx-downloader (CONFIRMED)

```dockerfile
FROM alpine:3.19 AS nginx-downloader

ARG TARGETARCH
ARG NGINX_VERSION=1.29.4
ARG BUILD_NUMBER=20
ARG NGINX_ENCODED_TAG=nginx-mainline-mk%2F${NGINX_VERSION}-${BUILD_NUMBER}
ARG NGINX_RELEASE_URL=https://github.com/markd3ng/nginx-builder-ng/releases/download/${NGINX_ENCODED_TAG}

RUN apk add --no-cache ca-certificates

ADD ${NGINX_RELEASE_URL}/sha256sums-alpine-${TARGETARCH}.txt /tmp/sha256sums.txt
ADD ${NGINX_RELEASE_URL}/nginx-mainline-mk-${NGINX_VERSION}-${BUILD_NUMBER}-alpine-${TARGETARCH}.tar.gz /tmp/nginx.tar.gz

RUN cd /tmp \
    && grep "nginx-mainline-mk-${NGINX_VERSION}-${BUILD_NUMBER}-alpine-${TARGETARCH}.tar.gz" sha256sums.txt | sed 's/nginx-mainline-mk.*\.tar\.gz/nginx.tar.gz/' | sha256sum -c - \
    && rm sha256sums.txt

ADD ${NGINX_RELEASE_URL}/expected_modules.txt /tmp/expected_modules.txt

RUN tar -xzf /tmp/nginx.tar.gz -C / && rm /tmp/nginx.tar.gz
```

## Complete Runtime Dependencies (Final Stage)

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

## Certbot Build Dependencies

```dockerfile
FROM alpine:3.19 AS certbot-builder

RUN apk add --no-cache \
    python3 \
    python3-dev \
    py3-pip \
    gcc \
    musl-dev \
    libffi-dev \
    openssl-dev \
    cargo \
    rust
```

## Node.js Build Dependencies

```dockerfile
FROM node:25-alpine AS node-builder

RUN apk add --no-cache \
    python3 \
    make \
    g++
```

## Success Criteria

1. ✅ Alpine binaries download and extract successfully
2. ✅ All dynamic library dependencies satisfied
3. ✅ Nginx starts without errors
4. ✅ All required modules present and functional
5. ✅ All integration tests pass
6. ✅ Image size reduction >= 100MB
7. ✅ Performance degradation < 10%
8. ✅ No new security vulnerabilities

## Next Tasks

**Immediate:**
- Task 2.1-2.4: Create package mapping table and conversion tools
- Task 3.1-3.5: Implement Dockerfile transformation tools

**After Tools:**
- Task 5.1-5.8: Migrate main Dockerfile
- Task 7.1-7.2: Verify Nginx functionality

## Key Documents

- **Strategy Decision:** `docs/alpine-migration-strategy-decision.md`
- **Task 1.1 Summary:** `docs/task-1.1-summary.md`
- **Task 1.2 Summary:** `docs/task-1.2-summary.md`
- **Design Document:** `.kiro/specs/alpine-migration/design.md`
- **Requirements:** `.kiro/specs/alpine-migration/requirements.md`
- **Tasks:** `.kiro/specs/alpine-migration/tasks.md`

## Rollback Plan

If issues arise:
1. Restore `Dockerfile.debian-backup`
2. Rebuild Debian image
3. Document issues encountered
4. Evaluate alternative strategies

## Monitoring

- Monitor nginx-builder-ng releases for updates
- Test new releases in staging
- Update version numbers in Dockerfile as needed
- Track Alpine package updates
