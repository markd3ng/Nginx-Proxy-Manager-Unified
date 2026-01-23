# nginx-proxy-manager-unified
#
# 统一 Dockerfile: 多阶段构建
# Stage 0: NPM Source (拉取官方最新代码)
# Stage 1: Node modules builder (编译 native 模块)
# Stage 2: Frontend builder
# Stage 3: Final image (无编译工具)

#############
# Stage 0: NPM Source (拉取官方最新代码)
#############
FROM debian:trixie-slim AS npm-source

ARG NPM_VERSION=v2.13.6

RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# 拉取官方 NPM 最新代码
RUN git clone --depth 1 --branch ${NPM_VERSION} https://github.com/NginxProxyManager/nginx-proxy-manager.git /npm-source

# 修复官方代码中的 nginx test bug (error_log off 语法错误)
# 将 "error_log off;" 替换为 "error_log /dev/null;"
RUN sed -i 's/error_log off;/error_log \/dev\/null;/g' /npm-source/backend/internal/nginx.js

# 修复官方代码中可能存在的其他 nginx 配置问题
# 修复 log_format 中 $server 变量在 http 级别不存在的问题（如果存在）
RUN if [ -f /npm-source/docker/rootfs/etc/nginx/conf.d/include/log-proxy.conf ]; then \
        sed -i 's/\[Sent-to \$server\]/[Sent-to -]/g' /npm-source/docker/rootfs/etc/nginx/conf.d/include/log-proxy.conf; \
    fi

#############
# Stage 1: Node Modules Builder
#############
FROM node:25-slim AS node-builder

WORKDIR /build

# 安装编译 native 模块所需的工具
RUN apt-get update && apt-get install -y --no-install-recommends \
    python3 \
    make \
    g++ \
    && rm -rf /var/lib/apt/lists/*

# 先复制 package.json 以利用缓存
COPY --from=npm-source /npm-source/backend/package.json /npm-source/backend/yarn.lock ./

# 安装所有依赖并编译 native 模块
RUN yarn install --frozen-lockfile --network-timeout 300000

# 剪裁到生产依赖
RUN yarn install --production --frozen-lockfile --network-timeout 300000 \
    && yarn cache clean

#############
# Stage 2: Frontend Builder
#############
FROM node:25-slim AS frontend-builder

WORKDIR /build

COPY --from=npm-source /npm-source/frontend/package.json /npm-source/frontend/yarn.lock ./
RUN yarn install --frozen-lockfile --network-timeout 300000

COPY --from=npm-source /npm-source/frontend ./
RUN yarn locale-compile && yarn build

#############
# Stage 3: Certbot Builder (Python venv)
#############
FROM debian:trixie-slim AS certbot-builder

ENV DEBIAN_FRONTEND=noninteractive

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

# Rust for cryptography
RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
ENV PATH="/root/.cargo/bin:$PATH"

# Build certbot in venv
RUN python3 -m venv /opt/certbot/
ENV PATH="/opt/certbot/bin:$PATH"

RUN curl -L 'https://bootstrap.pypa.io/get-pip.py' | python3 \
    && pip install --no-cache-dir --upgrade pyopenssl \
    && pip install --no-cache-dir cffi certbot cryptography \
    && pip install --no-cache-dir tldextract zope pip-system-certs \
    && find /opt/certbot -type d -name '__pycache__' -exec rm -rf {} + 2>/dev/null || true \
    && find /opt/certbot -type f -name '*.pyc' -delete 2>/dev/null || true \
    && find /opt/certbot -type f -name '*.pyo' -delete 2>/dev/null || true \
    && rm -rf /opt/certbot/lib/python*/site-packages/pip* \
    && rm -rf /opt/certbot/lib/python*/site-packages/setuptools* \
    && rm -rf /opt/certbot/lib/python*/site-packages/wheel*

#############
# Stage 4: Nginx Downloader
#############
FROM debian:trixie-slim AS nginx-downloader

ARG TARGETARCH
ARG NGINX_VERSION
ARG NGINX_ENCODED_TAG
ARG NGINX_RELEASE_URL="https://github.com/markd3ng/nginx-builder-ng/releases/download/${NGINX_ENCODED_TAG}"

RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates && rm -rf /var/lib/apt/lists/*

ADD ${NGINX_RELEASE_URL}/sha256sums-${TARGETARCH}.txt /tmp/sha256sums.txt
ADD ${NGINX_RELEASE_URL}/nginx-mainline-mk-${NGINX_VERSION}-linux-${TARGETARCH}.tar.gz /tmp/nginx.tar.gz

RUN cd /tmp \
    && grep "nginx-mainline-mk-${NGINX_VERSION}-linux-${TARGETARCH}.tar.gz" sha256sums.txt | sed 's/nginx-mainline-mk.*\.tar\.gz/nginx.tar.gz/' | sha256sum -c - \
    && rm sha256sums.txt

ADD ${NGINX_RELEASE_URL}/expected_modules.txt /tmp/expected_modules.txt

#############
# Stage 5: Test CA
#############
FROM nginxproxymanager/testca AS testca

#############
# Final Stage: Production Image
#############
FROM debian:trixie-slim AS final

LABEL maintainer="Mark Deng"
SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ARG TARGETPLATFORM
ARG TARGETARCH
ARG BUILD_VERSION
ARG BUILD_COMMIT
ARG BUILD_DATE

ENV SUPPRESS_NO_CONFIG_WARNING=1 \
    S6_BEHAVIOUR_IF_STAGE2_FAILS=1 \
    S6_CMD_WAIT_FOR_SERVICES_MAXTIME=0 \
    S6_FIX_ATTRS_HIDDEN=1 \
    S6_KILL_FINISH_MAXTIME=10000 \
    S6_VERBOSITY=1 \
    NODE_ENV=production \
    NPM_BUILD_VERSION="${BUILD_VERSION}" \
    NPM_BUILD_COMMIT="${BUILD_COMMIT}" \
    NPM_BUILD_DATE="${BUILD_DATE}" \
    NODE_OPTIONS="--openssl-legacy-provider" \
    DEBIAN_FRONTEND=noninteractive \
    PUID=1000 \
    PGID=1000

# Runtime dependencies only (NO build tools!)
RUN echo "fs.file-max = 65535" > /etc/sysctl.conf \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
    apache2-utils \
    ca-certificates \
    curl \
    jq \
    libmaxminddb0 \
    libxml2 \
    libxslt1.1 \
    libgd3 \
    libpam0g \
    libzstd1 \
    libpcre2-8-0 \
    logrotate \
    openssl \
    python3 \
    python3-venv \
    tzdata \
    unzip \
    xz-utils \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/* \
    && rm -rf /var/cache/* /var/log/* /tmp/* /var/lib/dpkg/status-old

# Install Node.js and Yarn from tarballs (smaller than apt package)
ARG NODE_VERSION=v22.13.1
ARG YARN_VERSION=1.22.22
RUN curl -fsSL https://nodejs.org/dist/${NODE_VERSION}/node-${NODE_VERSION}-linux-x64.tar.xz \
    | tar -xJ -C /usr/local --strip-components=1 --no-same-owner \
    && curl -fsSL https://yarnpkg.com/downloads/${YARN_VERSION}/yarn-v${YARN_VERSION}.tar.gz \
    | tar -xz -C /opt \
    && ln -sf /opt/yarn-v${YARN_VERSION}/bin/yarn /usr/local/bin/yarn \
    && ln -sf /opt/yarn-v${YARN_VERSION}/bin/yarnpkg /usr/local/bin/yarnpkg \
    && ln -sf /usr/local/bin/node /usr/local/bin/nodejs \
    && ln -sf /usr/bin/python3 /usr/bin/python \
    && rm -rf /usr/local/include/node /usr/local/share/doc /usr/local/share/man

# Create npm user/group (required by nginx.conf)
RUN groupadd -g 1000 npm \
    && useradd -u 1000 -g npm -d /home/npm -m npm

# Copy Nginx from downloader
COPY --from=nginx-downloader /tmp/nginx.tar.gz /tmp/nginx.tar.gz
RUN mkdir -p /etc/nginx/modules
COPY --from=nginx-downloader /tmp/expected_modules.txt /etc/nginx/modules/expected_modules.txt
RUN tar -xzf /tmp/nginx.tar.gz -C / && rm /tmp/nginx.tar.gz

# Setup Nginx
RUN ldconfig \
    && mkdir -p /etc/nginx/conf.d \
    && mkdir -p /etc/nginx/conf.d/include \
    && mkdir -p /etc/nginx/nginx \
    && mkdir -p /run/nginx \
    && mkdir -p /tmp/nginx/body \
    && mkdir -p /var/cache/nginx \
    && mkdir -p /var/lib/nginx/cache/public \
    && mkdir -p /var/lib/nginx/cache/private \
    && mkdir -p /var/log/nginx \
    && mkdir -p /var/lib/logrotate \
    && touch /var/log/nginx/error.log \
    && touch /var/log/nginx/access.log \
    && ln -sf /usr/sbin/nginx /usr/local/bin/openresty \
    && ln -sf /usr/sbin/nginx /usr/bin/openresty

# Copy Certbot from builder and cleanup
COPY --from=certbot-builder /opt/certbot /opt/certbot
ENV PATH="/opt/certbot/bin:$PATH"
RUN ln -s /opt/certbot/bin/certbot /usr/bin/certbot \
    && find /opt/certbot -type d -name '__pycache__' -exec rm -rf {} + 2>/dev/null || true \
    && find /opt/certbot -type f -name '*.pyc' -delete 2>/dev/null || true

# s6 overlay
COPY docker/scripts/install-s6 /tmp/install-s6
RUN chmod +x /tmp/install-s6 && /tmp/install-s6 "${TARGETPLATFORM}" && rm -f /tmp/install-s6

EXPOSE 80 81 443

WORKDIR /app

# Copy pre-compiled node_modules from builder (NO native compile needed!)
COPY --from=node-builder /build/node_modules ./node_modules

# Copy backend source (from official NPM repo)
COPY --from=npm-source /npm-source/backend ./

# Copy pre-built frontend
COPY --from=frontend-builder /build/dist ./frontend

# Copy rootfs (s6 services, configs, etc.)
COPY docker/rootfs /
COPY --from=testca /home/step/certs/root_ca.crt /etc/ssl/certs/NginxProxyManager.crt

# Set execute permissions for all scripts and cleanup dev config
RUN find /etc/s6-overlay -name "*.sh" -exec chmod +x {} \; \
    && find /etc/s6-overlay -name 'run' -exec chmod +x {} \; \
    && find /etc/s6-overlay -name 'finish' -exec chmod +x {} \; \
    && chmod +x /usr/bin/common.sh \
    && chmod +x /usr/bin/check-health \
    && rm -rf /etc/s6-overlay/s6-rc.d/user/contents.d/frontend /etc/nginx/conf.d/dev.conf \
    && chmod 644 /etc/logrotate.d/nginx-proxy-manager

# Create /data directory structure required by nginx.conf
RUN mkdir -p /data/logs \
    && mkdir -p /data/nginx/custom \
    && mkdir -p /data/nginx/default_host \
    && mkdir -p /data/nginx/proxy_host \
    && mkdir -p /data/nginx/redirection_host \
    && mkdir -p /data/nginx/dead_host \
    && mkdir -p /data/nginx/temp \
    && mkdir -p /data/nginx/stream \
    && mkdir -p /etc/letsencrypt \
    && touch /data/logs/fallback_error.log \
    && echo "resolver 127.0.0.11 valid=10s;" > /etc/nginx/conf.d/include/resolvers.conf

# Smoke test
RUN nginx -t && openresty -V

VOLUME [ "/data", "/etc/letsencrypt" ]
HEALTHCHECK --interval=30s --timeout=3s CMD /usr/bin/check-health
ENTRYPOINT [ "/init" ]

LABEL org.label-schema.schema-version="1.0" \
    org.label-schema.license="MIT" \
    org.label-schema.name="nginx-proxy-manager-unified" \
    org.label-schema.description="Unified Docker container for Nginx Proxy Manager" \
    org.label-schema.url="https://github.com/markd3ng/Nginx-Proxy-Manager-Unified" \
    org.label-schema.vcs-url="https://github.com/markd3ng/Nginx-Proxy-Manager-Unified.git"
