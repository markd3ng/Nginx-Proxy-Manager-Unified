# Alpine Nginx Binary Verification Report

**Date:** 2026-01-24 15:45:21 UTC
**Task:** 1.1 楠岃瘉 nginx-builder-ng 鐨?Alpine 浜岃繘鍒舵枃浠?,
        ",
        

鉁?Alpine binaries are available from nginx-builder-ng
鉁?Both amd64 and arm64 architectures are supported
鉁?Checksums verified successfully
鉁?Binaries are ready for integration

## Binary Information

### Version
- **Nginx Version:** 1.29.4
- **Build Number:** 20
- **Release Tag:** nginx-mainline-mk/1.29.4-20

### Download URLs

#### AMD64 (x86_64)
``
https://github.com/markd3ng/nginx-builder-ng/releases/download/nginx-mainline-mk%2F1.29.4-20/nginx-mainline-mk-1.29.4-20-alpine-amd64.tar.gz
https://github.com/markd3ng/nginx-builder-ng/releases/download/nginx-mainline-mk%2F1.29.4-20/sha256sums-alpine-amd64.txt
``

#### ARM64 (aarch64)
``
https://github.com/markd3ng/nginx-builder-ng/releases/download/nginx-mainline-mk%2F1.29.4-20/nginx-mainline-mk-1.29.4-20-alpine-arm64.tar.gz
https://github.com/markd3ng/nginx-builder-ng/releases/download/nginx-mainline-mk%2F1.29.4-20/sha256sums-alpine-arm64.txt
``

### Expected Modules File
``
https://github.com/markd3ng/nginx-builder-ng/releases/download/nginx-mainline-mk%2F1.29.4-20/expected_modules.txt
``

## Runtime Dependencies

The following Alpine packages are required to run the Nginx binary:

``
apk add --no-cache libmaxminddb libxml2 libxslt gd linux-pam zstd-libs pcre2 openssl perl tzdata luajit
``

## Expected Modules

According to the upstream project, the following modules are included:

- http_ssl_module
- http_v2_module
- http_v3_module
- stream_ssl_module
- http_gzip_static_module
- http_realip_module
- http_stub_status_module
- ngx_devel_kit
- ngx_brotli
- set-misc-nginx-module
- headers-more-nginx-module
- zstd-nginx-module
- ngx_http_geoip2_module
- echo-nginx-module
- nchan
- nginx-rtmp-module
- ngx-fancyindex
- ngx_http_substitutions_filter_module
- ngx_http_auth_pam_module
- ngx_cache_purge
- nginx-dav-ext-module
- nginx-upload-progress-module
- lua-nginx-module

## Downloaded Files

- **arm64**: 6.98 MB
- **amd64**: 6.63 MB

## Conclusion

The nginx-builder-ng project provides fully functional Alpine Linux binaries for both amd64 and arm64 architectures. These binaries are compiled with musl libc and include all necessary modules for Nginx Proxy Manager.

**Recommendation:** Use Strategy A - directly use upstream Alpine precompiled binary files.

## Dockerfile Integration

To use these binaries in the Dockerfile, update the nginx-downloader stage:

``dockerfile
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
``

## Next Steps

1. 鉁?Verified Alpine binaries are available
2. Update Dockerfile to use Alpine base images
3. Update nginx-downloader stage to download Alpine tarballs
4. Install Alpine runtime dependencies in final stage
5. Test full integration with Nginx Proxy Manager

