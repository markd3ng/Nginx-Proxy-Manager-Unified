# 设计文档：Alpine Linux 迁移

## 概述

本设计文档详细说明了将 Nginx Proxy Manager Unified 从基于 Debian 的容器镜像（debian:trixie-slim，约 74MB）迁移到 Alpine Linux（alpine:3.19，约 7MB）的技术方案。迁移的主要目标是将最终镜像大小减少 100-150MB，同时保持完整功能、兼容性并通过所有现有测试。

**✅ 迁移策略已确认（2026-01-24）**：基于 Task 1.1 的全面验证，我们确认使用**策略 A - 直接使用 nginx-builder-ng 提供的 Alpine 预编译二进制文件**。详细的策略决策文档请参见：`docs/alpine-migration-strategy-decision.md`

### 设计目标

1. **镜像大小优化**：将最终镜像大小减少至少 100MB
2. **功能完整性**：保持所有现有功能正常运行
3. **测试兼容性**：确保所有现有测试通过
4. **多架构支持**：支持 amd64 和 arm64 架构
5. **性能维持**：确保性能不降低超过 10%
6. **安全态势**：维持或改善当前安全水平

### 关键挑战

1. **C 库差异**：从 glibc（Debian）迁移到 musl libc（Alpine）
2. **包管理器差异**：从 apt 迁移到 apk
3. **包名称映射**：Debian 和 Alpine 包名称不同
4. **Nginx 二进制兼容性**：上游 nginx-builder-ng 项目的二进制文件可能不兼容 Alpine
5. **Node.js 原生模块**：需要针对 musl libc 重新编译
6. **Python/Certbot 依赖**：cryptography 包需要特定的编译依赖

## 架构

### 当前架构（Debian 基础）

当前 Dockerfile 采用多阶段构建策略：

```
Stage 0: npm-source (debian:trixie-slim)
  └─> 拉取官方 NPM 源代码并修复已知 bug

Stage 1: node-builder (node:25-slim)
  └─> 编译 Node.js 原生模块

Stage 2: frontend-builder (node:25-slim)
  └─> 构建前端资源

Stage 3: certbot-builder (debian:trixie-slim)
  └─> 在 Python venv 中构建 Certbot

Stage 4: nginx-downloader (debian:trixie-slim)
  └─> 从 nginx-builder-ng 下载预编译的 Nginx 二进制文件

Stage 5: testca (nginxproxymanager/testca)
  └─> 测试 CA 证书

Final Stage: final (debian:trixie-slim)
  └─> 组装最终运行时镜像
```

### 目标架构（Alpine 基础）

迁移后的架构将保持相同的多阶段结构，但所有基础镜像将替换为 Alpine 等效版本：

```
Stage 0: npm-source (alpine:3.19)
  └─> 拉取官方 NPM 源代码并修复已知 bug

Stage 1: node-builder (node:25-alpine)
  └─> 使用 Alpine 构建工具编译 Node.js 原生模块

Stage 2: frontend-builder (node:25-alpine)
  └─> 构建前端资源

Stage 3: certbot-builder (alpine:3.19)
  └─> 在 Python venv 中构建 Certbot（使用 Alpine 依赖）

Stage 4: nginx-downloader (alpine:3.19) ✅ 策略 A 已确认
  └─> 从 nginx-builder-ng 下载 Alpine 预编译的 Nginx 二进制文件
  └─> 使用 nginx-mainline-mk/1.29.4-20 或更高版本
  └─> 支持 amd64 和 arm64 架构

Stage 5: testca (nginxproxymanager/testca)
  └─> 测试 CA 证书（保持不变）

Final Stage: final (alpine:3.19)
  └─> 组装最终运行时镜像（使用 Alpine 运行时依赖）
  └─> 安装 Nginx 运行时库（libmaxminddb, libxml2, libxslt, gd, linux-pam, zstd-libs, pcre2, openssl, perl, tzdata, luajit）
```

**关键变更**：
- Stage 4 重命名为 `nginx-downloader`（从 `nginx-handler`）以反映其职责
- 确认使用策略 A：直接下载 nginx-builder-ng 的 Alpine 二进制文件
- 无需本地编译 Nginx（策略 C）
- 无需修改上游项目（策略 B）

### 架构决策记录

#### ADR-1: 上游项目评估优先 ✅ 已完成

**决策**：在进行任何迁移工作之前，必须首先全面评估 nginx-builder-ng 上游项目。

**理由**：
- nginx-builder-ng 提供预编译的 Nginx 二进制文件，这是系统的核心组件
- 二进制文件的 glibc 依赖可能与 Alpine 的 musl libc 不兼容
- 需要确定是修改上游项目还是在本地编译 Nginx

**影响**：
- 迁移策略取决于上游评估结果
- 可能需要与上游项目协作或 fork 项目
- 可能需要在 unified 项目中添加 Nginx 编译逻辑

**评估结果（Task 1.1）**：
- ✅ nginx-builder-ng 从 nginx-mainline-mk/1.29.4-20 版本开始提供原生 Alpine 支持
- ✅ 二进制文件使用 musl libc 编译，完全兼容 Alpine
- ✅ 所有必需的模块都已包含
- ✅ 多架构支持（amd64, arm64）已验证
- ✅ 所有运行时依赖在 Alpine 中可用

**最终决策**：使用策略 A（直接使用上游 Alpine 预编译二进制文件）

#### ADR-1.1: 确认使用策略 A - 上游 Alpine 预编译二进制文件 ✅ 已确认

**决策日期**：2026-01-24  
**决策**：正式确认使用策略 A（直接使用 nginx-builder-ng 提供的 Alpine 预编译二进制文件）作为 Alpine 迁移的 Nginx 处理策略。

**理由**：
1. **上游支持已验证**：nginx-builder-ng 提供原生 Alpine Linux 二进制文件（nginx-mainline-mk/1.29.4-20+）
2. **完整的模块覆盖**：所有 Nginx Proxy Manager 所需的模块都已包含
3. **多架构支持**：amd64 和 arm64 架构都已验证可用
4. **运行时依赖可用**：所有动态库依赖都在 Alpine 仓库中可用
5. **简单性和可维护性**：最小化更改，最低维护负担
6. **大小优化**：Alpine 二进制文件紧凑（~6-7 MB）

**替代方案评估**：
- **策略 B（修改上游）**：不需要 - 上游已提供 Alpine 支持
- **策略 C（本地编译）**：不推荐 - 增加复杂性，当上游提供功能完整的二进制文件时不必要

**影响**：
- Dockerfile 更改最小化（仅更新下载 URL 和基础镜像）
- 无需添加 Nginx 编译逻辑
- 维护负担最低（跟随上游发布）
- 可以快速迁移到 Alpine

**风险和缓解**：
- **风险**：上游停止提供 Alpine 支持
  - **可能性**：低
  - **影响**：高
  - **缓解**：可以切换到策略 C；保留 Dockerfile.debian-backup 用于回滚
- **风险**：未来版本缺少模块
  - **可能性**：低
  - **影响**：中
  - **缓解**：监控上游发布；如有问题与上游沟通
- **风险**：Alpine 兼容性问题
  - **可能性**：低
  - **影响**：中
  - **缓解**：Task 1.1 验证确认兼容性；计划全面测试

**成功标准**：
1. ✅ Alpine 二进制文件成功下载和解压
2. ✅ 所有动态库依赖满足
3. ✅ Nginx 无错误启动
4. ✅ 所有必需的模块存在且功能正常
5. ✅ 所有集成测试通过
6. ✅ 镜像大小减少 >= 100MB
7. ✅ 性能下降 < 10%
8. ✅ 无新的安全漏洞引入

**文档**：详细的策略决策文档位于 `docs/alpine-migration-strategy-decision.md`

#### ADR-2: 保持多阶段构建结构

**决策**：保持现有的多阶段构建结构，仅替换基础镜像和包管理命令。

**理由**：
- 多阶段构建已经过优化，结构清晰
- 最小化迁移风险
- 便于回滚和并行测试

**影响**：
- 迁移工作主要集中在包管理器和依赖项映射
- 构建逻辑保持不变
- 更容易维护和理解

#### ADR-3: 使用官方 Alpine Node.js 镜像

**决策**：使用官方 `node:25-alpine` 镜像作为 Node.js 构建阶段的基础。

**理由**：
- 官方镜像已针对 Alpine 优化
- 包含必要的构建工具
- 减少维护负担

**影响**：
- Node.js 原生模块将自动针对 musl libc 编译
- 需要确保所有原生模块与 musl libc 兼容

## 组件和接口

### 1. 上游项目评估组件

**职责**：评估 nginx-builder-ng 项目及其 Nginx 二进制文件的 Alpine 兼容性。

**输入**：
- nginx-builder-ng GitHub 仓库 URL
- 当前使用的 Nginx 版本和架构

**输出**：
- 兼容性评估报告
- 迁移策略建议
- 所需修改清单

**关键操作**：
1. 克隆 nginx-builder-ng 仓库
2. 分析构建脚本和 Dockerfile
3. 识别 Debian 特定依赖
4. 下载预编译的 Nginx 二进制文件
5. 使用 `ldd` 检查动态库依赖
6. 验证所有依赖库在 Alpine 中可用
7. 测试二进制文件在 Alpine 容器中的运行

### 2. 包管理器转换组件

**职责**：将 Dockerfile 中的 apt 命令转换为 apk 命令。

**输入**：
- 原始 Dockerfile 内容
- 包名称映射表

**输出**：
- 更新后的 Dockerfile（使用 apk 命令）

**转换规则**：
```
apt-get update              → apk update
apt-get install -y          → apk add --no-cache
apt-get install --no-install-recommends → apk add --no-cache
apt-get clean               → (删除，apk 不需要)
rm -rf /var/lib/apt/lists/* → rm -rf /var/cache/apk/*
```

### 3. 包名称映射组件

**职责**：维护 Debian 和 Alpine 包名称之间的映射关系。

**映射表**：

| Debian 包 | Alpine 包 | 说明 |
|-----------|-----------|------|
| build-essential | alpine-sdk | 基础构建工具 |
| python3-dev | python3-dev | Python 开发头文件 |
| python3-venv | python3 | Alpine 的 python3 包含 venv |
| libssl-dev | openssl-dev | OpenSSL 开发库 |
| libffi-dev | libffi-dev | FFI 开发库 |
| libaugeas0 | augeas-libs | Augeas 运行时库 |
| pkg-config | pkgconf | 包配置工具 |
| ca-certificates | ca-certificates | CA 证书 |
| curl | curl | HTTP 客户端 |
| git | git | 版本控制 |
| make | make | 构建工具 |
| g++ | g++ | C++ 编译器 |
| gcc | gcc | C 编译器 |
| apache2-utils | apache2-utils | Apache 工具（htpasswd 等）|
| jq | jq | JSON 处理器 |
| libmaxminddb0 | libmaxminddb | MaxMind DB 库 |
| libxml2 | libxml2 | XML 解析库 |
| libxslt1.1 | libxslt | XSLT 库 |
| libgd3 | gd | GD 图形库 |
| libpam0g | linux-pam | PAM 认证库 |
| libzstd1 | zstd-libs | Zstandard 压缩库 |
| libpcre2-8-0 | pcre2 | PCRE2 正则表达式库 |
| logrotate | logrotate | 日志轮转工具 |
| openssl | openssl | OpenSSL 工具 |
| tzdata | tzdata | 时区数据 |
| unzip | unzip | 解压工具 |
| xz-utils | xz | XZ 压缩工具 |

**特殊情况**：
- `python3-venv`：Alpine 的 `python3` 包已包含 venv 模块
- `nodejs`：使用官方 `node:25-alpine` 镜像或 `nodejs` 包
- `yarn`：需要从 tarball 安装或使用 `yarn` 包

### 4. Nginx 处理组件

**职责**：根据策略决策处理 Nginx 二进制文件。

**✅ CONFIRMED STRATEGY: 策略 A - 使用上游预编译二进制文件**

**决策日期**：2026-01-24  
**决策依据**：Task 1.1 验证确认 nginx-builder-ng 提供完全功能的 Alpine Linux 二进制文件

**前提条件**：
- ✅ nginx-builder-ng 的二进制文件与 Alpine 兼容（已验证）
- ✅ 所有动态库依赖在 Alpine 中可用（已确认）
- ✅ 所有必需的 Nginx 模块已包含（已验证）

**实现**：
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

**运行时依赖**：
```dockerfile
# 在 final stage 中安装这些包
RUN apk add --no-cache \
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

**优势**：
- ✅ 最简单的实现 - 最少的更改
- ✅ 最低的维护负担 - 上游处理编译
- ✅ 最快的迁移路径 - 无需构建基础设施
- ✅ 自动更新 - 跟随上游发布
- ✅ 多架构支持已提供（amd64, arm64）
- ✅ 经过验证的稳定性 - 上游项目测试的二进制文件
- ✅ 更小的镜像大小 - 优化的 Alpine 构建（~6-7 MB）

**已验证的模块**：
- 核心模块：SSL, HTTP/2, HTTP/3, Stream, Gzip, RealIP, Stub Status
- 第三方模块：Brotli, Zstandard, GeoIP2, Lua, RTMP, WebDAV, PAM Auth, Cache Purge, 等

**版本信息**：
- Nginx 版本：1.29.4
- 构建编号：20
- 发布标签：nginx-mainline-mk/1.29.4-20

---

**备选策略 B：在上游项目中添加 Alpine 支持** ❌ 不需要

**状态**：已过时 - nginx-builder-ng 已提供原生 Alpine 支持

**前提条件**：
- 上游项目愿意接受 Alpine 支持
- 修改相对简单

**不选择原因**：nginx-builder-ng 从 nginx-mainline-mk/1.29.4-20 版本开始已提供原生 Alpine 支持，无需此策略。

---

**备选策略 C：在 unified 项目中本地编译 Nginx** ❌ 不推荐

**状态**：仅在策略 A 不可用或不足时考虑

**前提条件**：
- 上游修改不可行或过于复杂
- 需要完全控制编译过程

**实现**：
```dockerfile
FROM alpine:3.19 AS nginx-builder

RUN apk add --no-cache \
    alpine-sdk \
    linux-headers \
    pcre2-dev \
    openssl-dev \
    zlib-dev \
    libxslt-dev \
    gd-dev \
    geoip-dev \
    libmaxminddb-dev \
    perl-dev \
    readline-dev \
    ncurses-dev \
    zstd-dev \
    libxml2-dev

# 下载 Nginx 源代码和模块
RUN wget https://nginx.org/download/nginx-${NGINX_VERSION}.tar.gz \
    && tar -xzf nginx-${NGINX_VERSION}.tar.gz

# 配置和编译
WORKDIR /nginx-${NGINX_VERSION}
RUN ./configure \
    --prefix=/usr/share/nginx \
    --sbin-path=/usr/sbin/nginx \
    --conf-path=/etc/nginx/nginx.conf \
    # ... 其他配置选项 ...
    && make -j$(nproc) \
    && make install
```

**不推荐原因**：
- 显著增加构建复杂性
- 更长的构建时间
- 更高的维护负担
- 需要维护构建脚本和依赖
- 当上游提供完全功能的二进制文件时不必要

**使用场景**：仅在以下情况考虑：
- 上游停止提供 Alpine 二进制文件
- 需要上游未提供的自定义模块
- 需要特定的编译选项

---

**策略决策总结**：

基于 Task 1.1 的全面验证，我们确认使用**策略 A（使用上游预编译二进制文件）**。这是最优选择，因为：
1. nginx-builder-ng 已提供原生 Alpine 支持
2. 所有必需的模块都已包含
3. 实现简单，维护负担最小
4. 多架构支持已验证
5. 所有运行时依赖在 Alpine 中可用

详细的策略决策文档请参见：`docs/alpine-migration-strategy-decision.md`

### 5. Certbot 构建组件

**职责**：在 Alpine 环境中构建 Certbot 及其依赖。

**关键依赖**：
- Python 3
- pip
- cryptography（需要 Rust 编译器）
- OpenSSL 开发库
- libffi 开发库

**实现**：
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

# 创建 venv
RUN python3 -m venv /opt/certbot
ENV PATH="/opt/certbot/bin:$PATH"

# 安装 Certbot
RUN pip install --no-cache-dir --upgrade pip \
    && pip install --no-cache-dir certbot cryptography cffi \
    && pip install --no-cache-dir tldextract zope pip-system-certs

# 清理
RUN find /opt/certbot -type d -name '__pycache__' -exec rm -rf {} + \
    && find /opt/certbot -type f -name '*.pyc' -delete
```

**注意事项**：
- Alpine 的 `cargo` 和 `rust` 包用于编译 `cryptography`
- 使用 `--no-cache-dir` 减少镜像大小
- 清理 Python 缓存文件

### 6. Node.js 模块构建组件

**职责**：编译 Node.js 原生模块以兼容 musl libc。

**实现**：
```dockerfile
FROM node:25-alpine AS node-builder

WORKDIR /build

# 安装构建工具
RUN apk add --no-cache \
    python3 \
    make \
    g++

# 复制 package.json
COPY --from=npm-source /npm-source/backend/package.json \
     /npm-source/backend/yarn.lock ./

# 安装依赖（原生模块将针对 musl libc 编译）
RUN yarn install --frozen-lockfile --network-timeout 300000

# 剪裁到生产依赖
RUN yarn install --production --frozen-lockfile --network-timeout 300000 \
    && yarn cache clean
```

**关键点**：
- 使用 `node:25-alpine` 确保 Node.js 与 musl libc 兼容
- 原生模块在安装时自动针对 musl libc 编译
- 需要 `python3`、`make`、`g++` 用于编译原生模块

### 7. 最终镜像组装组件

**职责**：组装最终的运行时镜像，仅包含运行时依赖。

**运行时依赖**：
```dockerfile
FROM alpine:3.19 AS final

RUN apk add --no-cache \
    apache2-utils \
    ca-certificates \
    curl \
    jq \
    libmaxminddb \
    libxml2 \
    libxslt \
    gd \
    linux-pam \
    zstd-libs \
    pcre2 \
    logrotate \
    openssl \
    python3 \
    tzdata \
    unzip \
    xz \
    bash \
    nodejs \
    yarn
```

**关键点**：
- 仅安装运行时库，不包含开发头文件
- 使用 `--no-cache` 避免缓存 apk 索引
- 确保所有运行时依赖都已映射到 Alpine 包

## 数据模型

### 包映射表数据结构

```typescript
interface PackageMapping {
  debianPackage: string;
  alpinePackage: string;
  notes?: string;
  requiresCompilation?: boolean;
  alternativePackages?: string[];
}

const packageMappings: PackageMapping[] = [
  {
    debianPackage: "build-essential",
    alpinePackage: "alpine-sdk",
    notes: "包含 gcc, g++, make 等基础构建工具"
  },
  {
    debianPackage: "python3-venv",
    alpinePackage: "python3",
    notes: "Alpine 的 python3 包已包含 venv 模块"
  },
  // ... 更多映射
];
```

### Nginx 兼容性评估结果

```typescript
interface NginxCompatibilityReport {
  binaryPath: string;
  architecture: "amd64" | "arm64";
  dynamicLibraries: {
    library: string;
    availableInAlpine: boolean;
    alpinePackage?: string;
  }[];
  isCompatible: boolean;
  recommendedStrategy: "use-upstream" | "modify-upstream" | "local-compile";
  issues: string[];
  recommendations: string[];
}
```

### 迁移策略决策

```typescript
interface MigrationStrategy {
  strategy: "use-upstream" | "modify-upstream" | "local-compile";
  rationale: string;
  implementationSteps: string[];
  estimatedEffort: "low" | "medium" | "high";
  risks: string[];
  mitigations: string[];
}
```


## 错误处理

### 1. 包不可用错误

**场景**：Debian 包在 Alpine 中没有直接等效项。

**处理策略**：
1. 检查包映射表中的替代包
2. 如果没有替代包，记录缺失的包
3. 评估是否可以从源代码编译
4. 如果无法解决，标记为阻塞问题并寻求替代方案

**示例**：
```bash
# 如果包不存在
if ! apk search ${ALPINE_PACKAGE} > /dev/null 2>&1; then
  echo "ERROR: Package ${ALPINE_PACKAGE} not found in Alpine repositories"
  echo "Debian package: ${DEBIAN_PACKAGE}"
  echo "Please check package mapping table for alternatives"
  exit 1
fi
```

### 2. 二进制不兼容错误

**场景**：预编译的 Nginx 二进制文件依赖 glibc，无法在 Alpine 上运行。

**检测**：
```bash
# 在 Alpine 容器中测试二进制文件
docker run --rm -v $(pwd)/nginx:/nginx alpine:3.19 /nginx -v
# 如果失败，输出错误信息
```

**处理策略**：
1. 使用 `ldd` 检查动态库依赖
2. 识别缺失或不兼容的库
3. 如果所有库都可用，安装缺失的 Alpine 包
4. 如果存在 glibc 特定依赖，切换到本地编译策略

### 3. 原生模块编译失败

**场景**：Node.js 原生模块在 Alpine 上编译失败。

**常见原因**：
- 缺少构建工具（python3, make, g++）
- 缺少开发头文件（-dev 包）
- musl libc 不兼容的代码

**处理策略**：
1. 确保所有构建工具已安装
2. 检查模块文档，查找 Alpine 特定要求
3. 如果模块不兼容 musl libc，寻找替代模块
4. 考虑使用预编译的 Alpine 兼容版本

**示例**：
```dockerfile
# 确保构建工具可用
RUN apk add --no-cache python3 make g++ linux-headers

# 如果特定模块失败，尝试单独安装
RUN yarn add ${MODULE_NAME} || \
    (echo "ERROR: Failed to install ${MODULE_NAME}" && \
     echo "Check module compatibility with musl libc" && \
     exit 1)
```

### 4. Certbot 安装失败

**场景**：cryptography 包编译失败。

**常见原因**：
- 缺少 Rust 编译器
- 缺少 OpenSSL 或 libffi 开发库
- 内存不足

**处理策略**：
```dockerfile
# 确保所有依赖已安装
RUN apk add --no-cache \
    python3-dev \
    py3-pip \
    gcc \
    musl-dev \
    libffi-dev \
    openssl-dev \
    cargo \
    rust

# 增加 pip 超时时间
RUN pip install --no-cache-dir --timeout 600 certbot cryptography
```

### 5. 镜像大小未达到目标

**场景**：迁移后镜像大小减少少于 100MB。

**诊断步骤**：
1. 使用 `docker history` 分析每层大小
2. 识别最大的层
3. 检查是否有未清理的缓存或临时文件

**优化策略**：
```dockerfile
# 合并 RUN 命令以减少层数
RUN apk add --no-cache package1 package2 \
    && command1 \
    && command2 \
    && rm -rf /tmp/* /var/cache/apk/*

# 使用多阶段构建，仅复制必要文件
COPY --from=builder /build/output /app

# 清理不必要的文件
RUN find /opt/certbot -type d -name '__pycache__' -exec rm -rf {} + \
    && find /opt/certbot -type f -name '*.pyc' -delete
```

### 6. 测试失败

**场景**：现有测试在 Alpine 镜像上失败。

**诊断步骤**：
1. 识别失败的测试
2. 检查测试日志，查找错误消息
3. 确定是功能问题还是环境问题

**常见问题**：
- 路径差异（Alpine 使用不同的默认路径）
- 命令行为差异（busybox vs GNU coreutils）
- 时区或区域设置问题

**处理策略**：
```dockerfile
# 如果测试依赖 GNU coreutils
RUN apk add --no-cache coreutils

# 如果测试依赖 bash 特定功能
RUN apk add --no-cache bash

# 设置时区
RUN apk add --no-cache tzdata \
    && cp /usr/share/zoneinfo/UTC /etc/localtime \
    && echo "UTC" > /etc/timezone
```

### 7. s6-overlay 兼容性问题

**场景**：s6-overlay 在 Alpine 上行为异常。

**检查点**：
1. 验证 s6-overlay 版本与 Alpine 兼容
2. 检查脚本中的 bash 特定语法
3. 验证所有路径和权限正确

**处理策略**：
```dockerfile
# 确保 bash 可用（如果 s6 脚本使用 bash）
RUN apk add --no-cache bash

# 设置正确的权限
RUN find /etc/s6-overlay -name "*.sh" -exec chmod +x {} \; \
    && find /etc/s6-overlay -name 'run' -exec chmod +x {} \; \
    && find /etc/s6-overlay -name 'finish' -exec chmod +x {} \;
```

### 8. 性能下降

**场景**：Alpine 版本性能比 Debian 版本低 10% 以上。

**诊断步骤**：
1. 运行性能基准测试
2. 使用 profiling 工具识别瓶颈
3. 比较 musl libc 和 glibc 的性能特征

**优化策略**：
- 调整 Nginx 配置（worker_processes, worker_connections）
- 优化 Node.js 配置（--max-old-space-size）
- 考虑使用 Alpine Edge 版本获取最新优化

### 9. 回滚场景

**触发条件**：
- 关键功能失败
- 性能下降超过可接受范围
- 安全问题
- 无法在合理时间内解决的阻塞问题

**回滚步骤**：
1. 停止部署 Alpine 版本
2. 恢复 Debian 版本的 Dockerfile
3. 重新构建和部署 Debian 镜像
4. 记录回滚原因和遇到的问题
5. 制定改进计划

**回滚命令**：
```bash
# 恢复 Debian Dockerfile
git checkout main -- Dockerfile

# 重新构建
docker build -t npm-unified:debian .

# 部署
docker push npm-unified:debian
```

## 测试策略

### 测试方法概述

本项目采用双重测试方法：
- **单元测试**：验证特定示例、边缘情况和错误条件
- **属性测试**：通过随机生成的输入验证通用属性

两种测试方法是互补的，共同确保全面覆盖。单元测试捕获具体的 bug，属性测试验证通用正确性。

### 单元测试策略

单元测试应专注于：
1. **具体示例**：演示正确行为的特定案例
2. **集成点**：组件之间的交互
3. **边缘情况**：空输入、极大值、特殊字符等
4. **错误条件**：无效输入、缺失依赖、权限问题等

**测试框架**：根据组件选择合适的测试框架
- Shell 脚本：`bats` (Bash Automated Testing System)
- Dockerfile：`container-structure-test` 或 `dgoss`
- Node.js 代码：`jest` 或 `mocha`

**示例单元测试**：
```bash
# 测试包映射
@test "debian package maps to correct alpine package" {
  result=$(map_package "build-essential")
  [ "$result" = "alpine-sdk" ]
}

# 测试边缘情况
@test "handles unknown package gracefully" {
  run map_package "nonexistent-package"
  [ "$status" -eq 1 ]
  [[ "$output" =~ "not found" ]]
}

# 测试 Nginx 二进制
@test "nginx binary runs on alpine" {
  docker run --rm alpine:3.19 /usr/sbin/nginx -v
  [ "$?" -eq 0 ]
}
```

### 属性测试策略

属性测试验证跨所有输入的通用属性。每个属性测试必须：
- 运行至少 100 次迭代（由于随机化）
- 引用设计文档中的属性
- 使用标签格式：**Feature: alpine-migration, Property {number}: {property_text}**

**属性测试库**：
- Shell 脚本：手动实现随机输入生成
- TypeScript/JavaScript：`fast-check`
- Python：`hypothesis`

**属性测试配置**：
```javascript
// 使用 fast-check 进行属性测试
import fc from 'fast-check';

// 配置最小迭代次数
const propertyConfig = {
  numRuns: 100,  // 最小 100 次迭代
  verbose: true
};
```

### 集成测试

**测试范围**：
1. 完整的镜像构建流程
2. 多架构构建（amd64, arm64）
3. 所有服务启动和运行
4. 代理功能端到端测试
5. SSL 证书管理
6. 身份验证和授权

**测试环境**：
- 使用 Docker Compose 启动完整环境
- 使用真实的测试数据和配置
- 模拟生产环境条件

**测试脚本示例**：
```bash
#!/bin/bash
# integration-test.sh

# 构建 Alpine 镜像
docker build -t npm-unified:alpine-test .

# 启动容器
docker run -d --name npm-test -p 81:81 npm-unified:alpine-test

# 等待服务启动
sleep 10

# 测试健康检查
curl -f http://localhost:81/api/health || exit 1

# 测试代理功能
# ... 更多测试 ...

# 清理
docker stop npm-test
docker rm npm-test
```

### 性能测试

**测试指标**：
1. 请求吞吐量（requests/second）
2. 响应延迟（p50, p95, p99）
3. 内存使用
4. CPU 使用
5. 启动时间

**基准测试工具**：
- `wrk` 或 `ab` 用于 HTTP 负载测试
- `docker stats` 用于资源监控

**性能测试脚本**：
```bash
#!/bin/bash
# performance-test.sh

# 运行 Debian 版本基准测试
docker run -d --name npm-debian npm-unified:debian
wrk -t4 -c100 -d30s http://localhost:81/ > debian-results.txt
docker stop npm-debian

# 运行 Alpine 版本基准测试
docker run -d --name npm-alpine npm-unified:alpine
wrk -t4 -c100 -d30s http://localhost:81/ > alpine-results.txt
docker stop npm-alpine

# 比较结果
python3 compare-performance.py debian-results.txt alpine-results.txt
```

**性能验收标准**：
- 吞吐量下降不超过 10%
- 延迟增加不超过 10%
- 内存使用减少（由于镜像更小）

### 安全测试

**测试内容**：
1. 漏洞扫描（使用 Trivy 或 Grype）
2. SSL/TLS 配置验证
3. 权限和访问控制
4. 敏感信息泄露检查

**安全测试脚本**：
```bash
#!/bin/bash
# security-test.sh

# 漏洞扫描
trivy image npm-unified:alpine

# SSL 配置测试
testssl.sh https://localhost:443

# 检查容器以非 root 用户运行
docker inspect npm-unified:alpine | jq '.[0].Config.User'
```

### 回归测试

**目标**：确保所有现有功能在 Alpine 版本上正常工作。

**测试套件**：
1. 运行所有现有的单元测试
2. 运行所有现有的集成测试
3. 运行所有现有的端到端测试

**CI/CD 集成**：
```yaml
# .github/workflows/test-alpine.yml
name: Test Alpine Migration

on: [push, pull_request]

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Build Alpine image
        run: docker build -t npm-unified:alpine-test .
      
      - name: Run unit tests
        run: ./scripts/run-unit-tests.sh
      
      - name: Run integration tests
        run: ./scripts/run-integration-tests.sh
      
      - name: Run performance tests
        run: ./scripts/run-performance-tests.sh
      
      - name: Security scan
        run: trivy image npm-unified:alpine-test
```

### 测试文档

每个测试必须包含：
1. 测试目的和范围
2. 前提条件
3. 测试步骤
4. 预期结果
5. 实际结果
6. 通过/失败状态

**测试报告模板**：
```markdown
# Alpine 迁移测试报告

## 测试概述
- 测试日期：YYYY-MM-DD
- 测试人员：[姓名]
- 测试版本：[版本号]

## 测试结果摘要
- 总测试数：X
- 通过：Y
- 失败：Z
- 跳过：W

## 详细测试结果

### 单元测试
- [测试名称]：通过/失败
- 详细信息：...

### 集成测试
- [测试名称]：通过/失败
- 详细信息：...

### 性能测试
- 吞吐量：X req/s（Debian：Y req/s，变化：Z%）
- 延迟 p95：X ms（Debian：Y ms，变化：Z%）

## 问题和建议
1. [问题描述]
   - 影响：高/中/低
   - 建议：[解决方案]
```


## 正确性属性

属性是一种特征或行为，应该在系统的所有有效执行中保持为真——本质上是关于系统应该做什么的形式化陈述。属性是人类可读规范和机器可验证正确性保证之间的桥梁。

### 属性反思

在分析了所有验收标准后，我识别出以下可测试的属性。大多数验收标准是特定的示例或边缘情况，而不是通用属性。以下是识别出的通用属性：

**通用属性（适用于所有输入）**：
1. 基础镜像替换（3.1）
2. 多阶段 FROM 指令更新（3.2）
3. 构建结构保留（3.3）
4. 包管理器命令转换（4.1-4.5）
5. 包名称映射（5.1-5.2）
6. 系统工具验证（9.5）

**冗余分析**：
- 属性 4.1-4.5 可以合并为一个综合的"包管理器命令转换"属性
- 属性 5.1-5.2 可以合并为一个"包名称映射"属性
- 其他大多数验收标准是特定示例，应该通过单元测试验证

### 属性列表

#### 属性 1：基础镜像替换一致性

*对于任何* 包含 `debian:trixie-slim` 的 Dockerfile，迁移后的 Dockerfile 应该将所有出现的 `debian:trixie-slim` 替换为 `alpine:3.19`，并且不应该包含任何 `debian:trixie-slim` 引用。

**验证：需求 3.1**

#### 属性 2：多阶段构建 FROM 指令完整更新

*对于任何* 多阶段 Dockerfile，迁移后所有 FROM 指令应该使用 Alpine 兼容的基础镜像（alpine:*、node:*-alpine 等），并且不应该包含任何 Debian 基础镜像引用。

**验证：需求 3.2**

#### 属性 3：构建阶段数量保持不变

*对于任何* Dockerfile，迁移前后的构建阶段数量（FROM 指令数量）应该相同，确保多阶段构建结构被保留。

**验证：需求 3.3**

#### 属性 4：包管理器命令转换正确性

*对于任何* 包含 apt/apt-get 命令的 Dockerfile RUN 指令，迁移后应该：
- `apt-get update` 转换为 `apk update`
- `apt-get install` 转换为 `apk add`
- `apt-get clean` 和 `/var/lib/apt/lists/*` 清理转换为 `/var/cache/apk/*` 清理
- `--no-install-recommends` 标志被移除（apk 默认行为）
- `-y` 标志在适当时转换为 `--no-cache`

**验证：需求 4.1, 4.2, 4.3, 4.4, 4.5**

#### 属性 5：包名称映射完整性

*对于任何* 在映射表中的 Debian 包名称，查询映射函数应该返回对应的 Alpine 包名称或替代方案；对于不在映射表中的包名称，应该返回错误或建议。

**验证：需求 5.1, 5.2**

#### 属性 6：系统工具可用性验证

*对于任何* 在脚本或配置中使用的系统工具，迁移后的镜像应该包含该工具或其 Alpine 等效工具，确保所有工具调用都能成功执行。

**验证：需求 9.5**

### 示例测试用例

以下是应该通过单元测试验证的关键示例和边缘情况：

#### 上游项目评估（需求 1）
- 验证 nginx-builder-ng 源代码分析完成
- 验证动态库依赖检查执行
- 验证兼容性报告生成
- 验证策略建议提供

#### 迁移策略决策（需求 2）
- 测试兼容二进制的策略选择
- 测试不兼容但可修改的策略选择
- 测试不可行修改的策略选择

#### 多架构支持（需求 3.4）
- 验证 amd64 架构镜像构建成功
- 验证 arm64 架构镜像构建成功

#### 特定包映射（需求 5.3, 5.4）
- 测试 `build-essential` → `alpine-sdk`
- 测试 `python3-dev` → `python3-dev`
- 测试 `libssl-dev` → `openssl-dev`
- 测试 `libcurl4` → `curl-dev`

#### musl libc 兼容性（需求 6）
- 验证 Node.js 原生模块针对 musl libc 编译
- 验证预编译二进制文件兼容性检查
- 验证 Nginx 动态库依赖满足

#### Node.js 安装（需求 7）
- 验证使用 node:25-alpine 镜像
- 验证构建工具（python3, make, g++）可用
- 验证 npm/yarn 命令执行成功

#### Python 和 Certbot（需求 8）
- 验证 Python 3 通过 apk 安装
- 验证 pip 可用
- 验证 Certbot 编译依赖安装
- 验证 Certbot 安装成功
- 验证 Certbot 功能正常

#### 系统工具（需求 9）
- 验证 bash 在需要时安装
- 验证 curl/wget 可用
- 验证 openssl 可用
- 验证 s6_overlay 兼容性

#### Nginx 处理（需求 10）
- 验证预编译二进制的动态库依赖
- 测试本地编译策略
- 验证 Nginx 启动成功
- 验证 Nginx 模块功能
- 验证配置文件兼容性

#### 镜像大小（需求 11）
- 测量 Alpine 镜像大小
- 比较 Debian 和 Alpine 镜像大小
- 验证大小减少 >= 100MB
- 生成大小报告

#### 功能测试（需求 12）
- 运行完整集成测试套件
- 验证代理功能测试通过
- 验证 SSL 证书管理测试通过
- 验证身份验证测试通过
- 验证多架构测试通过

#### 构建流程（需求 13）
- 验证 GitHub Actions 工作流成功
- 验证构建参数兼容性
- 验证多架构镜像生成
- 测试构建失败错误消息
- 验证构建时间在限制内

#### 回滚（需求 14）
- 验证 Debian Dockerfile 备份存在
- 验证回滚文档存在
- 测试回滚操作成功
- 验证镜像标签区分
- 验证并行部署可行

#### 文档（需求 15）
- 验证包映射表完整
- 验证兼容性问题文档
- 验证行为差异文档
- 验证故障排除指南
- 验证性能文档

#### 性能（需求 16）
- 测量请求吞吐量
- 测量响应延迟
- 比较性能指标
- 验证内存使用
- 测试性能下降处理

#### 安全（需求 17）
- 验证安全包安装
- 验证 SSL/TLS 功能
- 运行漏洞扫描
- 记录安全差异
- 验证扫描工具兼容性

### 属性测试实现指南

#### 属性 1-3：Dockerfile 转换属性

**测试库**：使用 shell 脚本和文本处理工具

**实现示例**：
```bash
#!/bin/bash
# 属性测试：基础镜像替换

# 生成随机 Dockerfile
generate_random_dockerfile() {
  local stages=$((RANDOM % 5 + 1))
  for i in $(seq 1 $stages); do
    echo "FROM debian:trixie-slim AS stage$i"
    echo "RUN apt-get update && apt-get install -y curl"
  done
}

# 运行 100 次迭代
for i in $(seq 1 100); do
  # 生成随机 Dockerfile
  dockerfile=$(generate_random_dockerfile)
  
  # 执行迁移
  migrated=$(echo "$dockerfile" | migrate_dockerfile)
  
  # 验证属性 1：所有 debian:trixie-slim 被替换
  if echo "$migrated" | grep -q "debian:trixie-slim"; then
    echo "FAIL: Property 1 violated - debian:trixie-slim still present"
    exit 1
  fi
  
  # 验证属性 2：所有 FROM 使用 Alpine 镜像
  if echo "$migrated" | grep "^FROM" | grep -v -E "(alpine:|node:.*-alpine)"; then
    echo "FAIL: Property 2 violated - non-Alpine base image found"
    exit 1
  fi
  
  # 验证属性 3：阶段数量不变
  original_stages=$(echo "$dockerfile" | grep -c "^FROM")
  migrated_stages=$(echo "$migrated" | grep -c "^FROM")
  if [ "$original_stages" -ne "$migrated_stages" ]; then
    echo "FAIL: Property 3 violated - stage count changed"
    exit 1
  fi
done

echo "PASS: All 100 iterations passed"
```

**标签**：`Feature: alpine-migration, Property 1-3: Dockerfile transformation properties`

#### 属性 4：包管理器命令转换

**测试库**：使用 shell 脚本

**实现示例**：
```bash
#!/bin/bash
# 属性测试：包管理器命令转换

# 生成随机 apt 命令
generate_random_apt_command() {
  local commands=(
    "apt-get update"
    "apt-get install -y curl"
    "apt-get install --no-install-recommends -y wget"
    "apt-get clean"
    "rm -rf /var/lib/apt/lists/*"
  )
  echo "${commands[$((RANDOM % ${#commands[@]}))]}"
}

# 运行 100 次迭代
for i in $(seq 1 100); do
  # 生成随机命令
  apt_cmd=$(generate_random_apt_command)
  
  # 执行转换
  apk_cmd=$(convert_package_manager_command "$apt_cmd")
  
  # 验证转换规则
  case "$apt_cmd" in
    "apt-get update")
      [[ "$apk_cmd" == "apk update" ]] || exit 1
      ;;
    *"apt-get install"*)
      [[ "$apk_cmd" =~ "apk add" ]] || exit 1
      [[ "$apk_cmd" =~ "--no-cache" ]] || exit 1
      [[ ! "$apk_cmd" =~ "--no-install-recommends" ]] || exit 1
      ;;
    "apt-get clean")
      [[ "$apk_cmd" == "" ]] || exit 1  # 应该被移除
      ;;
    *"/var/lib/apt/lists/"*)
      [[ "$apk_cmd" =~ "/var/cache/apk/" ]] || exit 1
      ;;
  esac
done

echo "PASS: All 100 iterations passed"
```

**标签**：`Feature: alpine-migration, Property 4: Package manager command conversion`

#### 属性 5：包名称映射

**测试库**：使用 TypeScript 和 fast-check

**实现示例**：
```typescript
import fc from 'fast-check';

// 包映射表
const packageMappings = new Map([
  ['build-essential', 'alpine-sdk'],
  ['python3-dev', 'python3-dev'],
  ['libssl-dev', 'openssl-dev'],
  // ... 更多映射
]);

// 属性测试：包名称映射
describe('Feature: alpine-migration, Property 5: Package name mapping', () => {
  it('should map all known Debian packages to Alpine packages', () => {
    fc.assert(
      fc.property(
        fc.constantFrom(...Array.from(packageMappings.keys())),
        (debianPackage) => {
          const alpinePackage = mapPackageName(debianPackage);
          return alpinePackage === packageMappings.get(debianPackage);
        }
      ),
      { numRuns: 100 }
    );
  });

  it('should handle unknown packages gracefully', () => {
    fc.assert(
      fc.property(
        fc.string().filter(s => !packageMappings.has(s)),
        (unknownPackage) => {
          const result = mapPackageName(unknownPackage);
          // 应该返回错误或建议
          return result === null || result.startsWith('ERROR:') || result.startsWith('SUGGESTION:');
        }
      ),
      { numRuns: 100 }
    );
  });
});
```

**标签**：`Feature: alpine-migration, Property 5: Package name mapping completeness`

### 测试覆盖率目标

- **属性测试**：每个属性至少 100 次迭代
- **单元测试**：覆盖所有示例和边缘情况
- **集成测试**：覆盖所有功能需求
- **性能测试**：覆盖所有性能指标
- **安全测试**：覆盖所有安全需求

### 测试执行顺序

1. **单元测试**：首先运行，快速验证基本功能
2. **属性测试**：验证通用属性
3. **集成测试**：验证组件集成
4. **性能测试**：验证性能目标
5. **安全测试**：验证安全态势

### 持续集成

所有测试应该在 CI/CD 管道中自动运行：

```yaml
# .github/workflows/test-alpine-migration.yml
name: Alpine Migration Tests

on: [push, pull_request]

jobs:
  unit-tests:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - name: Run unit tests
        run: ./scripts/run-unit-tests.sh

  property-tests:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - name: Run property tests
        run: ./scripts/run-property-tests.sh

  integration-tests:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - name: Build Alpine image
        run: docker build -t npm-unified:alpine-test .
      - name: Run integration tests
        run: ./scripts/run-integration-tests.sh

  performance-tests:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - name: Run performance tests
        run: ./scripts/run-performance-tests.sh

  security-tests:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - name: Build Alpine image
        run: docker build -t npm-unified:alpine-test .
      - name: Run security scan
        run: trivy image npm-unified:alpine-test
```

