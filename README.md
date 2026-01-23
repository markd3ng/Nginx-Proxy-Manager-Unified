# nginx-proxy-manager-unified

统一的 Nginx Proxy Manager Docker 镜像构建仓库。

## 特性

- 🚀 **统一构建** — 单一仓库，从编译到容器一站式完成
- 🏗️ **多阶段构建** — 最终镜像不含编译工具
- ⚡ **并行架构** — AMD64/ARM64 同时构建
- 📦 **精简镜像** — 预估 ~600-800MB
- 🔄 **官方代码** — 自动拉取最新官方 NPM 代码，确保功能完整性
- 🔧 **Bug 修复** — 自动修复官方代码中的已知问题（如 nginx test 错误）

## 目录结构

```
nginx-proxy-manager-unified/
├── .github/workflows/    # CI 配置
├── builder/              # Nginx 编译脚本 (原 nginx-builder-ng)
├── docker/               # 镜像配置 (原 nginx-base-image)
│   ├── rootfs/          # s6 服务配置
│   ├── scripts/         # 安装脚本
│   └── files/           # 配置文件
├── app/                  # 应用代码 (原 nginx-proxy-manager-app)
│   ├── backend/         # Node.js 后端
│   └── frontend/        # React 前端
└── Dockerfile           # 统一多阶段 Dockerfile
```

## 构建阶段

| 阶段 | 基础镜像 | 用途 |
|------|---------|------|
| `npm-source` | debian:trixie-slim | 拉取官方 NPM 最新代码 |
| `node-builder` | node:22-slim | 编译 native 模块 |
| `frontend-builder` | node:22-slim | 构建前端 |
| `certbot-builder` | debian:trixie-slim | 构建 Certbot venv |
| `nginx-downloader` | debian:trixie-slim | 下载预编译 Nginx |
| `final` | debian:trixie-slim | 最终运行时 |

## 使用

### 本地构建

```bash
docker buildx build \
  --build-arg NGINX_VERSION=1.29.4-41 \
  --build-arg NGINX_ENCODED_TAG=nginx-mainline-mk%2F1.29.4-41 \
  --build-arg NPM_VERSION=v2.13.6 \
  -t npm-unified:local .
```

### 拉取镜像

```bash
docker pull ghcr.io/markd3ng/nginx-proxy-manager-unified:latest
```

## 许可证

MIT
