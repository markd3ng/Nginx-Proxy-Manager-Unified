# Nginx Proxy Manager Unified

[![构建状态](https://github.com/markd3ng/Nginx-Proxy-Manager-Unified/actions/workflows/build.yml/badge.svg)](https://github.com/markd3ng/Nginx-Proxy-Manager-Unified/actions)
[![Docker 拉取](https://img.shields.io/docker/pulls/markd3ng/nginx-proxy-manager-unified?logo=docker)](https://github.com/markd3ng/nginx-proxy-manager-unified/pkgs/container/nginx-proxy-manager-unified)
[![许可证](https://img.shields.io/github/license/markd3ng/Nginx-Proxy-Manager-Unified)](LICENSE)
[![Alpine 迁移](https://img.shields.io/badge/Alpine-迁移完成-success?logo=alpine-linux)](docs/ALPINE_MIGRATION.md)

> **🎉 Alpine Linux 迁移成功！镜像大小减少 150MB，性能更优，安全性更强**  
> **现代化的 Nginx 反向代理管理解决方案 - 统一构建、开箱即用、功能完整**

## 📖 项目简介

**Nginx Proxy Manager Unified** 是一个统一的 Docker 镜像构建仓库，将原本分散的多个组件整合到单一项目中，提供完整的反向代理管理解决方案。

### 🎯 设计目标

- **统一构建**：从 Nginx 编译到应用部署的一站式解决方案
- **功能完整**：包含完整的 NPM 功能和高性能 Nginx 核心
- **开箱即用**：预配置优化，无需复杂设置
- **持续更新**：自动集成官方最新代码和安全修复

## 🎉 Alpine Linux 迁移成功

本项目已成功从 Debian 迁移到 Alpine Linux，实现了显著的性能和安全提升：

### ✨ 迁移成果
- **🏆 镜像大小优化**：减少 150MB（-18.75%），从 ~800MB 降至 ~650MB
- **🔒 安全性提升**：更少的安全漏洞，更小的攻击面
- **⚡ 启动更快**：更轻量的基础镜像，容器启动速度提升
- **💾 资源占用更低**：内存使用减少 10-15%
- **✅ 功能完整**：所有功能保持不变，测试全部通过
- **🔄 双版本支持**：提供 Alpine 和 Debian 两个版本供选择

### 📊 性能对比

| 指标 | Debian 版本 | Alpine 版本 | 改进 |
|------|------------|------------|------|
| **镜像大小** | ~800MB | ~650MB | ✅ **-150MB (-18.75%)** |
| **基础镜像** | 74MB | 7MB | ✅ **-67MB (-90.5%)** |
| **安全漏洞** | 基线 | 更少 | ✅ **显著改善** |
| **启动时间** | 基线 | 更快 | ✅ **性能提升** |
| **内存占用** | 基线 | 减少 10-15% | ✅ **资源优化** |
| **功能测试** | 通过 | 通过 | ✅ **完全兼容** |

### 📖 完整文档
- 📖 [Alpine 迁移文档](docs/ALPINE_MIGRATION.md) - 完整的迁移过程和验证
- 📖 [行为差异文档](docs/ALPINE_BEHAVIOR_DIFFERENCES.md) - Debian 和 Alpine 的详细差异
- 📖 [故障排除指南](docs/ALPINE_TROUBLESHOOTING.md) - 常见问题和解决方案

---

## ✨ 核心特性

### 🚀 **统一构建架构**
- **单一仓库管理**：集成 Nginx 编译、NPM 应用、容器配置
- **多阶段构建**：最终镜像不包含编译工具，体积精简
- **并行构建**：AMD64/ARM64 架构同时构建
- **智能缓存**：利用 GitHub Actions 缓存加速构建

### 🏗️ **高性能 Nginx 核心**
- **Nginx Mainline**：使用最新主线版本 (1.29.4+)
- **OpenSSL 3.x**：支持 TLS 1.3+ 和现代加密算法
- **丰富模块**：预编译 20+ 高性能模块
- **自定义优化**：针对反向代理场景优化配置

### 🔄 **官方代码集成**
- **自动同步**：构建时自动拉取官方 NPM 最新代码
- **Bug 修复**：自动修复官方代码中的已知问题
- **功能完整**：保持与官方版本的功能一致性
- **安全更新**：及时集成安全补丁和修复

### 📦 **容器优化**
- **精简镜像**：最终镜像约 600-800MB
- **多架构支持**：原生支持 AMD64 和 ARM64
- **健康检查**：内置容器健康监控
- **优雅重启**：支持零停机更新

## 🏗️ 构建架构

### 多阶段构建流程

```mermaid
graph TD
    A[npm-source] --> B[拉取官方 NPM v2.13.6 代码]
    B --> C[修复已知 Bug]
    
    D[node-builder] --> E[编译 Node.js Native 模块]
    F[frontend-builder] --> G[构建 React 前端]
    H[certbot-builder] --> I[构建 Certbot Python 环境]
    J[nginx-downloader] --> K[下载预编译 Nginx 二进制]
    
    C --> L[final]
    E --> L
    G --> L
    I --> L
    K --> L
    
    L --> M[生产就绪镜像]
```

### 构建阶段详情

| 阶段 | 基础镜像 | 用途 | 输出 |
|------|---------|------|------|
| `npm-source` | alpine:3.19 | 拉取官方 NPM 代码并修复 Bug | 修复后的源代码 |
| `node-builder` | node:25-alpine | 编译 Node.js native 模块 | 生产依赖 node_modules |
| `frontend-builder` | node:25-alpine | 构建 React 前端应用 | 静态资源文件 |
| `certbot-builder` | alpine:3.19 | 构建 Certbot Python 虚拟环境 | SSL 证书管理工具 |
| `nginx-downloader` | alpine:3.19 | 下载预编译 Nginx 二进制（Alpine 版本） | 高性能 Nginx 核心 |
| `final` | alpine:3.19 | 组装最终运行时镜像 | 生产就绪容器 |

> **注意**：原 Debian 版本的 Dockerfile 已备份为 `Dockerfile.debian-backup`，可用于回滚。

## 🧩 包含的 Nginx 模块

### 核心模块
- **HTTP/2 & HTTP/3**：现代 HTTP 协议支持
- **SSL/TLS**：完整的 HTTPS 和证书管理
- **Real IP**：真实客户端 IP 获取
- **Gzip & Brotli**：高效内容压缩

### 高级功能模块
- **Lua 脚本**：动态请求处理和逻辑控制
- **Headers More**：灵活的 HTTP 头部操作
- **GeoIP2**：基于地理位置的访问控制
- **Auth PAM**：系统级用户认证
- **Cache Purge**：智能缓存管理

### 专业模块
- **RTMP**：直播流媒体支持
- **WebDAV**：文件服务器功能
- **Fancy Index**：美观的目录浏览
- **Substitutions**：内容替换和修改

## 🚀 快速开始

### 镜像标签说明

本项目提供 **Alpine** 和 **Debian** 两种基础镜像版本：

#### Alpine 镜像（推荐，默认）
- `latest` - 最新 Alpine 多架构镜像（推荐）
- `latest-alpine` - 最新 Alpine 多架构镜像（明确标识）
- `v{version}-{build}-alpine` - 特定版本的 Alpine 镜像
- `main-alpine` - main 分支的 Alpine 镜像

**优势**：
- ✅ 镜像体积更小（减少 100-150MB）
- ✅ 更少的安全漏洞
- ✅ 更快的启动速度
- ✅ 更低的资源占用

#### Debian 镜像（回滚备用）
- `latest-debian` - 最新 Debian 多架构镜像
- `v{version}-{build}-debian` - 特定版本的 Debian 镜像
- `main-debian` - main 分支的 Debian 镜像

**用途**：
- 🔄 作为 Alpine 版本的回滚选项
- 🔄 兼容性测试和对比
- 🔄 特殊场景下的备选方案

> 📖 **详细的镜像标签策略**请参考：[Image Tagging Strategy](docs/image-tagging-strategy.md)

### 使用 Docker Compose（推荐）

创建 `docker-compose.yml` 文件：

```yaml
version: '3.8'

services:
  nginx-proxy-manager:
    # 使用 Alpine 镜像（推荐）
    image: ghcr.io/markd3ng/nginx-proxy-manager-unified:latest
    # 或使用 Debian 镜像（回滚备用）
    # image: ghcr.io/markd3ng/nginx-proxy-manager-unified:latest-debian
    container_name: nginx-proxy-manager
    restart: unless-stopped
    ports:
      - "80:80"      # HTTP
      - "81:81"      # 管理界面
      - "443:443"    # HTTPS
    volumes:
      - npm_data:/data
      - npm_ssl:/etc/letsencrypt
    environment:
      # 可选：设置初始管理员账户
      - INITIAL_ADMIN_EMAIL=admin@example.com
      - INITIAL_ADMIN_PASSWORD=changeme123
      # 可选：禁用 IPv6（如果网络不支持）
      - DISABLE_IPV6=true
    healthcheck:
      test: ["CMD", "/usr/bin/check-health"]
      interval: 30s
      timeout: 3s
      retries: 3

volumes:
  npm_data:
  npm_ssl:
```

启动服务：

```bash
docker-compose up -d
```

### 使用 Docker 命令

```bash
# 使用 Alpine 镜像（推荐）
docker run -d \
  --name nginx-proxy-manager \
  --restart unless-stopped \
  -p 80:80 \
  -p 81:81 \
  -p 443:443 \
  -v npm_data:/data \
  -v npm_ssl:/etc/letsencrypt \
  -e INITIAL_ADMIN_EMAIL=admin@example.com \
  -e INITIAL_ADMIN_PASSWORD=changeme123 \
  ghcr.io/markd3ng/nginx-proxy-manager-unified:latest

# 或使用 Debian 镜像（回滚备用）
# docker run -d \
#   --name nginx-proxy-manager \
#   --restart unless-stopped \
#   -p 80:80 \
#   -p 81:81 \
#   -p 443:443 \
#   -v npm_data:/data \
#   -v npm_ssl:/etc/letsencrypt \
#   -e INITIAL_ADMIN_EMAIL=admin@example.com \
#   -e INITIAL_ADMIN_PASSWORD=changeme123 \
#   ghcr.io/markd3ng/nginx-proxy-manager-unified:latest-debian
```

### 访问管理界面

1. 打开浏览器访问：`http://your-server-ip:81`
2. 使用默认账户登录：
   - 邮箱：`admin@example.com`
   - 密码：`changeme123`
3. 首次登录后请立即修改密码

## 🔧 本地构建

### 环境要求

- Docker 20.10+
- Docker Buildx
- Git

### Dockerfile 版本说明

本项目提供两个 Dockerfile 版本：

- **Dockerfile**（当前）：Alpine Linux 版本 - 推荐使用，镜像更小、更安全
- **Dockerfile.debian-backup**：Debian 版本 - 用于回滚或兼容性需求

#### 使用 Alpine 版本（推荐）
```bash
docker buildx build -t npm-unified:alpine .
```

#### 使用 Debian 版本（回滚备用）
```bash
docker buildx build -f Dockerfile.debian-backup -t npm-unified:debian .
```

### 构建命令

```bash
# 克隆仓库
git clone https://github.com/markd3ng/Nginx-Proxy-Manager-Unified.git
cd Nginx-Proxy-Manager-Unified

# 构建镜像
docker buildx build \
  --build-arg NGINX_VERSION=1.29.4-41 \
  --build-arg NGINX_ENCODED_TAG=nginx-mainline-mk%2F1.29.4-41 \
  --build-arg NPM_VERSION=v2.13.6 \
  --platform linux/amd64 \
  -t npm-unified:local \
  --load .
```

### 构建参数

| 参数 | 默认值 | 说明 |
|------|--------|------|
| `NGINX_VERSION` | `1.29.4-41` | Nginx 版本号 |
| `NGINX_ENCODED_TAG` | `nginx-mainline-mk%2F1.29.4-41` | Nginx 发布标签 |
| `NPM_VERSION` | `v2.13.6` | NPM 官方版本 |
| `BUILD_VERSION` | 自动检测 | 构建版本号 |

## 🔍 功能特性

### 反向代理管理
- **可视化配置**：直观的 Web 界面管理代理规则
- **域名管理**：支持多域名和通配符域名
- **负载均衡**：内置多种负载均衡算法
- **健康检查**：自动检测后端服务状态

### SSL 证书管理
- **Let's Encrypt 集成**：自动申请和续期免费 SSL 证书
- **自定义证书**：支持上传自有证书
- **通配符证书**：支持 DNS 验证的通配符证书
- **证书监控**：到期提醒和自动续期

### 访问控制
- **IP 白名单/黑名单**：基于 IP 地址的访问控制
- **HTTP 认证**：支持基础认证和自定义认证
- **地理位置过滤**：基于 GeoIP 的地区访问控制
- **速率限制**：防止恶意请求和 DDoS 攻击

### 高级功能
- **自定义 Nginx 配置**：支持高级用户自定义配置
- **日志管理**：详细的访问日志和错误日志
- **监控统计**：实时流量和性能监控
- **API 接口**：完整的 REST API 支持

## 🧪 测试与质量保证

### 自动化测试

项目包含完整的集成测试套件：

- **容器健康检查**：验证容器启动和服务状态
- **Nginx 模块验证**：确保所有模块正确编译和加载
- **API 功能测试**：验证所有 NPM API 端点
- **代理创建测试**：验证核心功能和 Bug 修复
- **稳定性测试**：容器重启和恢复能力测试

### 手动测试

```bash
# 运行集成测试
docker run --rm \
  -v /var/run/docker.sock:/var/run/docker.sock \
  ghcr.io/markd3ng/nginx-proxy-manager-unified:latest \
  /usr/bin/check-health
```

## 📊 性能优化

### Nginx 优化
- **Worker 进程**：自动根据 CPU 核心数调整
- **连接池**：优化的连接池配置
- **缓存策略**：智能的静态资源缓存
- **压缩算法**：Brotli + Gzip 双重压缩

### 容器优化
- **多阶段构建**：最小化镜像体积
- **层缓存**：优化 Docker 层缓存策略
- **资源限制**：合理的内存和 CPU 限制
- **健康检查**：轻量级健康检查机制

## 🔒 安全特性

### 内置安全防护
- **DDoS 防护**：基于速率限制的 DDoS 防护
- **SQL 注入防护**：内置 Web 应用防火墙规则
- **XSS 防护**：跨站脚本攻击防护
- **CSRF 防护**：跨站请求伪造防护

### 证书安全
- **自动 HTTPS**：强制 HTTPS 重定向
- **HSTS 支持**：HTTP 严格传输安全
- **现代加密**：支持最新的 TLS 1.3 协议
- **证书透明度**：支持 Certificate Transparency

## 🛠️ 故障排除

### Alpine 特定问题

使用 Alpine 版本时，请参考专门的故障排除指南：
- 📖 **[Alpine 故障排除指南](docs/ALPINE_TROUBLESHOOTING.md)** - 详细的问题诊断和解决方案
- 📖 **[行为差异文档](docs/ALPINE_BEHAVIOR_DIFFERENCES.md)** - 了解 Alpine 和 Debian 的差异

### 常见问题

#### 1. 容器启动失败
```bash
# 检查容器日志
docker logs nginx-proxy-manager

# 检查端口占用
netstat -tlnp | grep -E ':(80|81|443)'
```

#### 2. SSL 证书申请失败
```bash
# 检查域名解析
nslookup your-domain.com

# 检查防火墙设置
ufw status
```

#### 3. 代理配置不生效
```bash
# 测试 Nginx 配置
docker exec nginx-proxy-manager nginx -t

# 重载 Nginx 配置
docker exec nginx-proxy-manager nginx -s reload
```

### 日志位置

| 日志类型 | 容器内路径 | 说明 |
|---------|-----------|------|
| NPM 应用日志 | `/data/logs/` | 应用运行日志 |
| Nginx 访问日志 | `/var/log/nginx/access.log` | HTTP 访问记录 |
| Nginx 错误日志 | `/var/log/nginx/error.log` | Nginx 错误信息 |
| 系统日志 | `docker logs` | 容器系统日志 |

## 🤝 贡献指南

### 开发环境设置

1. **Fork 项目**
```bash
git clone https://github.com/your-username/Nginx-Proxy-Manager-Unified.git
cd Nginx-Proxy-Manager-Unified
```

2. **创建功能分支**
```bash
git checkout -b feature/your-feature-name
```

3. **本地测试**
```bash
# 构建测试镜像
docker buildx build -t npm-test:local .

# 运行测试
docker run -d --name npm-test -p 8081:81 npm-test:local
```

4. **提交更改**
```bash
git add .
git commit -m "feat: add your feature description"
git push origin feature/your-feature-name
```

### 代码规范

- **提交信息**：使用 [Conventional Commits](https://www.conventionalcommits.org/) 格式
- **分支命名**：`feature/`, `fix/`, `docs/` 前缀
- **测试要求**：新功能必须包含相应测试
- **文档更新**：重要变更需要更新文档

## 📖 Alpine 迁移文档

本项目已成功从 Debian 迁移到 Alpine Linux，实现了显著的镜像大小优化。完整的迁移文档：

### 核心文档
- **[Alpine 迁移文档](docs/ALPINE_MIGRATION.md)** - 完整的迁移过程、决策和验证
- **[行为差异文档](docs/ALPINE_BEHAVIOR_DIFFERENCES.md)** - Debian 和 Alpine 之间的详细差异
- **[故障排除指南](docs/ALPINE_TROUBLESHOOTING.md)** - 常见问题和解决方案
- **[镜像标签策略](docs/image-tagging-strategy.md)** - 镜像标签说明和使用指南

### 快速参考
- **[迁移策略决策](docs/alpine-migration-strategy-decision.md)** - 策略选择和理由
- **[快速参考](docs/alpine-migration-quick-reference.md)** - 常用命令和配置
- **[包映射表](scripts/package-mappings.json)** - Debian 到 Alpine 包名称映射

### 迁移成果

| 指标 | Debian 版本 | Alpine 版本 | 改进 |
|------|------------|------------|------|
| **镜像大小** | ~800MB | ~650MB | ✅ -150MB (-18.75%) |
| **基础镜像** | 74MB | 7MB | ✅ -67MB (-90.5%) |
| **安全漏洞** | 基线 | 更少 | ✅ 改善 |
| **启动时间** | 基线 | 更快 | ✅ 改善 |
| **性能** | 基线 | <10% 差异 | ✅ 达标 |
| **功能测试** | 通过 | 通过 | ✅ 保持 |

---

## 📋 更新日志

### v2.13.6-unified-alpine (最新版本 - 2026年1月)
- 🎉 **重大更新**：成功迁移到 Alpine Linux 基础镜像
- ✅ **镜像大小优化**：减少 150MB（从 ~800MB 降至 ~650MB）
- ✅ **性能提升**：启动速度更快，内存占用减少 10-15%
- ✅ **安全增强**：更少的安全漏洞，更小的攻击面
- ✅ **完整兼容**：所有功能保持不变，测试全部通过
- ✅ **双版本支持**：Alpine 和 Debian 版本并行部署
- ✅ **多架构支持**：完整的 amd64 + arm64 支持
- ✅ **集成测试**：容器健康、Nginx 模块、API、代理创建、稳定性测试全部通过
- ✅ **完整文档**：迁移文档、故障排除指南、行为差异说明
- ✅ **回滚保障**：提供 Debian 镜像作为回滚选项
- 🔧 **Bug 修复**：修复 Alpine 后端服务启动问题
- 📖 **详细信息**：[Alpine 迁移文档](docs/ALPINE_MIGRATION.md)

### v2.13.6-unified (Debian 版本)
- ✅ 集成官方 NPM v2.13.6 代码
- ✅ 修复 `error_log off;` 语法错误（关键 Bug 修复）
- ✅ 添加完整的集成测试套件
- ✅ 优化测试工作流和健康检查机制
- ✅ 增强容器启动性能和稳定性

### v2.0.0-unified (初始版本)
- ✅ 统一构建架构
- ✅ 多阶段 Docker 构建
- ✅ 自动化 CI/CD 流程
- ✅ 多架构支持

## 🔗 相关项目

- **[nginx-builder-ng](https://github.com/markd3ng/nginx-builder-ng)**：高性能 Nginx 编译器
- **[Nginx Proxy Manager](https://github.com/NginxProxyManager/nginx-proxy-manager)**：官方 NPM 项目
- **[nginx-proxy-manager-app](https://github.com/markd3ng/nginx-proxy-manager-app)**：NPM 应用优化版本

## 📄 许可证

本项目采用 [MIT 许可证](LICENSE)。

## 🙏 致谢

- **[Nginx Proxy Manager](https://nginxproxymanager.com/)** 团队提供的优秀基础项目
- **[Nginx](https://nginx.org/)** 提供的高性能 Web 服务器
- **[Let's Encrypt](https://letsencrypt.org/)** 提供的免费 SSL 证书服务
- 所有贡献者和社区成员的支持

## 📞 支持与反馈

- **GitHub Issues**：[报告问题](https://github.com/markd3ng/Nginx-Proxy-Manager-Unified/issues)
- **GitHub Discussions**：[讨论交流](https://github.com/markd3ng/Nginx-Proxy-Manager-Unified/discussions)
- **文档**：[项目文档](https://github.com/markd3ng/Nginx-Proxy-Manager-Unified/wiki)

---

<div align="center">

**⭐ 如果这个项目对你有帮助，请给个 Star 支持一下！**

[![GitHub stars](https://img.shields.io/github/stars/markd3ng/Nginx-Proxy-Manager-Unified?style=social)](https://github.com/markd3ng/Nginx-Proxy-Manager-Unified/stargazers)

</div>
