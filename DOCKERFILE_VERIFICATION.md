# Dockerfile 完整性验证报告

## 验证日期
2026-01-26

## 验证目的
确保 Alpine 和 Debian Dockerfile 配置正确，各自使用对应平台的 Nginx 二进制文件。

---

## ✅ 关键配置验证

### 1. 基础镜像 (Base Images)

| Stage | Alpine (Dockerfile) | Debian (Dockerfile.debian-backup) | ✓ |
|-------|---------------------|-----------------------------------|---|
| npm-source | `alpine:3.19` | `debian:trixie-slim` | ✅ |
| node-builder | `node:25-alpine` | `node:25-slim` | ✅ |
| frontend-builder | `node:25-alpine` | `node:25-slim` | ✅ |
| certbot-builder | `alpine:3.19` | `debian:trixie-slim` | ✅ |
| nginx-downloader | `alpine:3.19` | `debian:trixie-slim` | ✅ |
| testca | `nginxproxymanager/testca` | `nginxproxymanager/testca` | ✅ |
| final | `alpine:3.19` | `debian:trixie-slim` | ✅ |

**结论**: ✅ 所有基础镜像配置正确，Alpine 使用 Alpine 镜像，Debian 使用 Debian 镜像。

---

### 2. Nginx 二进制文件下载 (Stage 4: nginx-downloader)

#### Alpine Dockerfile
```dockerfile
ADD ${NGINX_RELEASE_URL}/sha256sums-alpine-${TARGETARCH}.txt /tmp/sha256sums.txt
ADD ${NGINX_RELEASE_URL}/nginx-mainline-mk-${NGINX_VERSION}-alpine-${TARGETARCH}.tar.gz /tmp/nginx.tar.gz
```

**实际下载文件**:
- `sha256sums-alpine-amd64.txt` / `sha256sums-alpine-arm64.txt`
- `nginx-mainline-mk-1.29.4-20-alpine-amd64.tar.gz` / `nginx-mainline-mk-1.29.4-20-alpine-arm64.tar.gz`

**C 库**: musl libc  
**优化**: -Os (size-focused)  
**状态**: ✅ **正确** - Alpine 容器使用 Alpine 二进制文件

---

#### Debian Dockerfile
```dockerfile
ADD ${NGINX_RELEASE_URL}/sha256sums-debian-${TARGETARCH}.txt /tmp/sha256sums.txt
ADD ${NGINX_RELEASE_URL}/nginx-mainline-mk-${NGINX_VERSION}-linux-${TARGETARCH}.tar.gz /tmp/nginx.tar.gz
```

**实际下载文件**:
- `sha256sums-debian-amd64.txt` / `sha256sums-debian-arm64.txt`
- `nginx-mainline-mk-1.29.4-20-linux-amd64.tar.gz` / `nginx-mainline-mk-1.29.4-20-linux-arm64.tar.gz`

**C 库**: glibc  
**优化**: -O2 (performance-focused)  
**状态**: ✅ **正确** - Debian 容器使用 Debian/glibc 二进制文件

---

### 3. 包管理器命令

| 操作 | Alpine | Debian | ✓ |
|------|--------|--------|---|
| 更新索引 | `apk update` | `apt-get update` | ✅ |
| 安装包 | `apk add --no-cache` | `apt-get install -y --no-install-recommends` | ✅ |
| 清理缓存 | `rm -rf /var/cache/apk/*` | `rm -rf /var/lib/apt/lists/*` | ✅ |

**结论**: ✅ 包管理器命令使用正确。

---

### 4. 运行时依赖包映射

| 功能 | Alpine 包 | Debian 包 | ✓ |
|------|-----------|-----------|---|
| Apache 工具 | `apache2-utils` | `apache2-utils` | ✅ |
| CA 证书 | `ca-certificates` | `ca-certificates` | ✅ |
| HTTP 客户端 | `curl` | `curl` | ✅ |
| JSON 处理 | `jq` | `jq` | ✅ |
| MaxMind DB | `libmaxminddb` | `libmaxminddb0` | ✅ |
| XML 解析 | `libxml2` | `libxml2` | ✅ |
| XSLT | `libxslt` | `libxslt1.1` | ✅ |
| GD 图形库 | `gd` | `libgd3` | ✅ |
| PAM 认证 | `linux-pam` | `libpam0g` | ✅ |
| Zstandard | `zstd-libs` | `libzstd1` | ✅ |
| PCRE2 | `pcre2` | `libpcre2-8-0` | ✅ |
| 日志轮转 | `logrotate` | `logrotate` | ✅ |
| OpenSSL | `openssl` | `openssl` | ✅ |
| Python | `python3` | `python3` | ✅ |
| 时区数据 | `tzdata` | `tzdata` | ✅ |
| 解压工具 | `unzip` | `unzip` | ✅ |
| XZ 压缩 | `xz` | `xz-utils` | ✅ |
| LuaJIT | `luajit` | `libluajit-5.1-2` | ✅ |
| Perl | `perl` | `perl` | ✅ |
| Node.js | `nodejs` | 从 tarball 安装 | ✅ |
| Yarn | `yarn` | 从 tarball 安装 | ✅ |

**结论**: ✅ 所有运行时依赖正确映射。

---

### 5. Shell 配置

#### Alpine Dockerfile
```dockerfile
# Install bash first (required for SHELL directive)
RUN apk add --no-cache bash

# Set shell to bash with pipefail
SHELL ["/bin/bash", "-o", "pipefail", "-c"]
```

**状态**: ✅ **正确** - Alpine 默认使用 ash，需要先安装 bash

---

#### Debian Dockerfile
```dockerfile
SHELL ["/bin/bash", "-o", "pipefail", "-c"]
```

**状态**: ✅ **正确** - Debian 默认包含 bash，无需安装

---

### 6. 用户/组创建

| 操作 | Alpine | Debian | ✓ |
|------|--------|--------|---|
| 创建组 | `addgroup -g 1000 npm` | `groupadd -g 1000 npm` | ✅ |
| 创建用户 | `adduser -u 1000 -G npm -h /home/npm -D npm` | `useradd -u 1000 -g npm -d /home/npm -m npm` | ✅ |

**结论**: ✅ 用户/组创建命令使用正确的平台语法。

---

### 7. ldconfig 命令

| Dockerfile | 命令 | ✓ |
|------------|------|---|
| Alpine | `ldconfig /usr/local/lib/` | ✅ |
| Debian | `ldconfig` | ✅ |

**结论**: ✅ ldconfig 命令使用正确（Alpine 需要指定路径）。

---

### 8. Checksum 验证

#### Alpine
```bash
grep "nginx-mainline-mk-${NGINX_VERSION}-alpine-${TARGETARCH}.tar.gz" sha256sums.txt | \
  sed 's/nginx-mainline-mk.*\.tar\.gz/nginx.tar.gz/' | sha256sum -c -
```

**状态**: ✅ **正确** - 匹配 Alpine 二进制文件名

---

#### Debian
```bash
grep "nginx-mainline-mk-${NGINX_VERSION}-linux-${TARGETARCH}.tar.gz" sha256sums.txt | \
  sed 's/nginx-mainline-mk.*\.tar\.gz/nginx.tar.gz/' | sha256sum -c -
```

**状态**: ✅ **正确** - 匹配 Debian/Linux 二进制文件名

---

## ✅ nginx-builder-ng 发布验证

### 可用的二进制文件 (nginx-mainline-mk/1.29.4-20)

#### Debian/glibc 构建
- ✅ `nginx-mainline-mk-1.29.4-20-linux-amd64.tar.gz`
- ✅ `nginx-mainline-mk-1.29.4-20-linux-arm64.tar.gz`
- ✅ `sha256sums-debian-amd64.txt`
- ✅ `sha256sums-debian-arm64.txt`

#### Alpine/musl 构建
- ✅ `nginx-mainline-mk-1.29.4-20-alpine-amd64.tar.gz`
- ✅ `nginx-mainline-mk-1.29.4-20-alpine-arm64.tar.gz`
- ✅ `sha256sums-alpine-amd64.txt`
- ✅ `sha256sums-alpine-arm64.txt`

#### 共享文件
- ✅ `expected_modules.txt`

**结论**: ✅ 所有必需的二进制文件和 checksum 文件都可用。

---

## ✅ 多架构支持验证

| 架构 | Alpine 支持 | Debian 支持 | ✓ |
|------|-------------|-------------|---|
| amd64 (x86_64) | ✅ | ✅ | ✅ |
| arm64 (aarch64) | ✅ | ✅ | ✅ |

**结论**: ✅ 两个平台都支持 amd64 和 arm64 架构。

---

## ✅ CI/CD 工作流验证

### build-alpine 作业
```yaml
file: ./Dockerfile
build-args:
  NGINX_VERSION=${{ needs.resolve-versions.outputs.nginx_version }}
  NGINX_ENCODED_TAG=${{ needs.resolve-versions.outputs.nginx_encoded_tag }}
```

**状态**: ✅ **正确** - 使用 Alpine Dockerfile

---

### build-debian 作业
```yaml
file: ./Dockerfile.debian-backup
build-args:
  NGINX_VERSION=${{ needs.resolve-versions.outputs.nginx_version }}
  NGINX_ENCODED_TAG=${{ needs.resolve-versions.outputs.nginx_encoded_tag }}
```

**状态**: ✅ **正确** - 使用 Debian Dockerfile

---

## 🔍 潜在问题检查

### ❌ 已修复的问题

1. **问题 1**: Debian Dockerfile 错误使用 Alpine 二进制文件
   - **修复**: commit `fa33146` - 改为使用 Debian/glibc 二进制文件
   - **状态**: ✅ 已修复

2. **问题 2**: Debian Dockerfile 错误添加 musl 包
   - **修复**: commit `fa33146` - 移除 musl 包
   - **状态**: ✅ 已修复

3. **问题 3**: Nginx 下载 URL 中的双破折号
   - **修复**: commit `94fcbb3` - 移除 BUILD_NUMBER ARG
   - **状态**: ✅ 已修复

4. **问题 4**: Alpine Dockerfile 在安装 bash 前设置 SHELL
   - **修复**: commit `3f973c1` - 先安装 bash 再设置 SHELL
   - **状态**: ✅ 已修复

5. **问题 5**: Debian Dockerfile 缺少 LuaJIT 和 Perl 运行时依赖
   - **原因**: nginx 二进制编译了 lua-nginx-module 和 Perl 模块，需要 libluajit-5.1-2 和 perl 运行时库
   - **修复**: commit `dd11f1d` - 添加 libluajit-5.1-2 和 perl 包
   - **状态**: ✅ 已修复

---

## ✅ 最终验证结果

### Alpine Dockerfile (Dockerfile)
- ✅ 基础镜像: `alpine:3.19`
- ✅ Nginx 二进制: Alpine/musl 版本
- ✅ 包管理器: apk
- ✅ 运行时依赖: Alpine 包
- ✅ Shell: bash (需要安装)
- ✅ 用户管理: addgroup/adduser
- ✅ ldconfig: 带路径参数

### Debian Dockerfile (Dockerfile.debian-backup)
- ✅ 基础镜像: `debian:trixie-slim`
- ✅ Nginx 二进制: Debian/glibc 版本
- ✅ 包管理器: apt-get
- ✅ 运行时依赖: Debian 包
- ✅ Shell: bash (默认包含)
- ✅ 用户管理: groupadd/useradd
- ✅ ldconfig: 无参数

---

## 📊 总结

### ✅ 所有检查项通过

1. ✅ 基础镜像配置正确
2. ✅ Nginx 二进制文件匹配平台
3. ✅ 包管理器命令正确
4. ✅ 运行时依赖正确映射
5. ✅ Shell 配置正确
6. ✅ 用户/组创建正确
7. ✅ ldconfig 命令正确
8. ✅ Checksum 验证正确
9. ✅ 多架构支持完整
10. ✅ CI/CD 工作流正确

### 🎯 结论

**两个 Dockerfile 配置完全正确，没有发现任何问题。**

- Alpine 容器使用 Alpine/musl 二进制文件
- Debian 容器使用 Debian/glibc 二进制文件
- 所有平台特定的命令和依赖都正确配置
- CI/CD 工作流正确引用各自的 Dockerfile

**状态**: ✅ **准备就绪，可以进行 CI/CD 构建**

---

## 📝 验证人
Kiro AI Assistant

## 📅 验证日期
2026-01-26
