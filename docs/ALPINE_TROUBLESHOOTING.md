# Alpine Linux 故障排除指南

## 文档概述

本指南提供了在使用 Alpine Linux 版本的 Nginx Proxy Manager Unified 时可能遇到的常见问题及其解决方案。

**目标读者**：运维人员、系统管理员、开发者  
**适用版本**：Alpine 3.19 based images

## 目录

1. [构建问题](#构建问题)
2. [运行时问题](#运行时问题)
3. [Nginx 相关问题](#nginx-相关问题)
4. [SSL/TLS 问题](#ssltls-问题)
5. [网络问题](#网络问题)
6. [性能问题](#性能问题)
7. [Python/Certbot 问题](#pythoncertbot-问题)
8. [Node.js 问题](#nodejs-问题)
9. [权限问题](#权限问题)
10. [调试技巧](#调试技巧)

---

## 构建问题

### 问题 1：构建失败 - 包不存在

**症状**：
```
ERROR: unable to select packages:
  libmaxminddb0 (no such package)
```

**原因**：使用了 Debian 包名称而不是 Alpine 包名称

**解决方案**：
```dockerfile
# 错误：使用 Debian 包名
RUN apk add --no-cache libmaxminddb0

# 正确：使用 Alpine 包名
RUN apk add --no-cache libmaxminddb
```

**参考**：查看 [包映射表](../scripts/package-mappings.json)

---

### 问题 2：构建失败 - 无法下载 Nginx 二进制

**症状**：
```
ERROR: failed to download nginx tarball
404 Not Found
```

**原因**：
- Nginx 版本号或构建号不正确
- URL 编码错误
- 上游发布已删除

**解决方案**：

1. **检查版本号**：
```dockerfile
# 确认版本号和构建号正确
ARG NGINX_VERSION=1.29.4
ARG BUILD_NUMBER=20
```

2. **验证 URL**：
```bash
# 手动测试 URL
curl -I "https://github.com/markd3ng/nginx-builder-ng/releases/download/nginx-mainline-mk%2F1.29.4-20/nginx-mainline-mk-1.29.4-20-alpine-amd64.tar.gz"
```

3. **检查上游发布**：
访问 https://github.com/markd3ng/nginx-builder-ng/releases 确认发布存在

---

### 问题 3：构建失败 - Python cryptography 编译错误

**症状**：
```
error: can't find Rust compiler
```

**原因**：缺少 Rust 编译器（cryptography 包需要）

**解决方案**：
```dockerfile
RUN apk add --no-cache \
    python3-dev \
    py3-pip \
    gcc \
    musl-dev \
    libffi-dev \
    openssl-dev \
    cargo \
    rust
```


### 问题 4：构建失败 - Node.js 原生模块编译错误

**症状**：
```
gyp ERR! build error
gyp ERR! stack Error: `make` failed with exit code: 2
```

**原因**：缺少构建工具或头文件

**解决方案**：
```dockerfile
FROM node:25-alpine

# 安装构建工具
RUN apk add --no-cache \
    python3 \
    make \
    g++ \
    linux-headers

# 然后安装 npm 包
RUN npm install
```

---

### 问题 5：构建缓慢

**症状**：构建时间过长，特别是在安装 Python 包时

**原因**：
- 从源代码编译包
- 网络速度慢
- 没有使用构建缓存

**解决方案**：

1. **使用 BuildKit 缓存**：
```bash
docker buildx build --cache-from type=registry,ref=myregistry/myimage:cache .
```

2. **使用 pip 缓存**：
```dockerfile
RUN --mount=type=cache,target=/root/.cache/pip \
    pip install certbot cryptography
```

3. **并行构建**：
```dockerfile
# 使用多阶段构建并行化
FROM alpine:3.19 AS stage1
# ...

FROM alpine:3.19 AS stage2
# ...
```

---

## 运行时问题

### 问题 6：容器启动失败 - 找不到文件

**症状**：
```
exec /usr/bin/my-app: no such file or directory
```

**原因**：
- 二进制文件是为 glibc 编译的，不兼容 musl libc
- 文件路径错误
- 权限问题

**诊断**：
```bash
# 检查文件是否存在
docker run --rm myimage ls -la /usr/bin/my-app

# 检查动态库依赖
docker run --rm myimage ldd /usr/bin/my-app
```

**解决方案**：

1. **使用 Alpine 兼容的二进制**：
```dockerfile
# 确保使用 Alpine/musl 版本
ADD https://example.com/app-alpine-amd64 /usr/bin/my-app
```

2. **检查动态链接器**：
```bash
# Alpine 使用不同的动态链接器
# glibc: /lib64/ld-linux-x86-64.so.2
# musl:  /lib/ld-musl-x86_64.so.1
```

---

### 问题 7：容器启动失败 - 权限被拒绝

**症状**：
```
Permission denied: /usr/bin/my-app
```

**原因**：文件没有执行权限

**解决方案**：
```dockerfile
# 添加执行权限
RUN chmod +x /usr/bin/my-app

# 或在 COPY 时设置权限
COPY --chmod=755 my-app /usr/bin/my-app
```

---

### 问题 8：服务无法启动 - 缺少依赖库

**症状**：
```
error while loading shared libraries: libmaxminddb.so.0: cannot open shared object file
```

**原因**：缺少运行时依赖库

**诊断**：
```bash
# 检查缺少的库
docker run --rm myimage ldd /usr/sbin/nginx | grep "not found"
```

**解决方案**：
```dockerfile
# 安装缺少的运行时库
RUN apk add --no-cache libmaxminddb
```

**常见的 Nginx 运行时依赖**：
```dockerfile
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


---

## Nginx 相关问题

### 问题 9：Nginx 配置测试失败

**症状**：
```
nginx: [emerg] unknown directive "error_log off"
```

**原因**：Nginx 配置语法错误

**解决方案**：
```nginx
# 错误：error_log off; 不是有效语法
error_log off;

# 正确：使用 /dev/null
error_log /dev/null;
```

---

### 问题 10：Nginx 模块缺失

**症状**：
```
nginx: [emerg] unknown directive "brotli"
```

**原因**：Nginx 编译时未包含该模块

**诊断**：
```bash
# 检查已编译的模块
docker run --rm myimage nginx -V 2>&1 | grep -o 'with-[^ ]*'
```

**解决方案**：
- 确认使用的 nginx-builder-ng 版本包含所需模块
- 查看 `expected_modules.txt` 文件确认模块列表
- 如果模块缺失，联系上游或考虑本地编译

---

### 问题 11：Nginx 无法绑定端口

**症状**：
```
nginx: [emerg] bind() to 0.0.0.0:80 failed (13: Permission denied)
```

**原因**：
- 非 root 用户无法绑定 1024 以下的端口
- 端口已被占用

**解决方案**：

1. **以 root 用户运行**（不推荐）：
```dockerfile
USER root
```

2. **使用高端口**：
```nginx
listen 8080;
```

3. **使用 capabilities**：
```bash
docker run --cap-add=NET_BIND_SERVICE myimage
```

4. **检查端口占用**：
```bash
# 在宿主机上检查
netstat -tlnp | grep :80
```

---

## SSL/TLS 问题

### 问题 12：SSL 证书申请失败

**症状**：
```
Certbot failed to authenticate some domains
```

**原因**：
- 域名解析不正确
- 防火墙阻止了 80 或 443 端口
- Let's Encrypt 速率限制

**诊断**：
```bash
# 检查域名解析
nslookup your-domain.com

# 检查端口可达性
curl -I http://your-domain.com
```

**解决方案**：

1. **确认域名解析**：
```bash
# 域名应该指向服务器 IP
dig your-domain.com +short
```

2. **检查防火墙**：
```bash
# 确保 80 和 443 端口开放
ufw status
iptables -L -n
```

3. **使用 DNS 验证**（如果 HTTP 验证不可行）：
```bash
certbot certonly --dns-cloudflare --dns-cloudflare-credentials ~/.secrets/cloudflare.ini -d your-domain.com
```

---

### 问题 13：SSL 证书续期失败

**症状**：
```
Attempting to renew cert from /etc/letsencrypt/renewal/your-domain.com.conf produced an unexpected error
```

**原因**：
- Nginx 配置变更导致验证失败
- 证书文件权限问题
- Certbot 版本不兼容

**解决方案**：

1. **手动续期测试**：
```bash
docker exec npm-alpine certbot renew --dry-run
```

2. **检查 Nginx 配置**：
```bash
docker exec npm-alpine nginx -t
```

3. **检查证书文件权限**：
```bash
docker exec npm-alpine ls -la /etc/letsencrypt/live/
```

---

## 网络问题

### 问题 14：DNS 解析失败

**症状**：
```
Could not resolve host: example.com
```

**原因**：
- DNS 服务器配置错误
- 网络连接问题
- Alpine 的简化 DNS 解析器限制

**诊断**：
```bash
# 检查 DNS 配置
docker exec npm-alpine cat /etc/resolv.conf

# 测试 DNS 解析
docker exec npm-alpine nslookup example.com
```

**解决方案**：

1. **指定 DNS 服务器**：
```yaml
# docker-compose.yml
services:
  npm:
    dns:
      - 8.8.8.8
      - 8.8.4.4
```

2. **使用宿主机 DNS**：
```bash
docker run --dns-search=. myimage
```

---

### 问题 15：IPv6 连接问题

**症状**：
```
Cannot connect via IPv6
```

**原因**：
- 网络不支持 IPv6
- IPv6 配置错误

**解决方案**：

1. **禁用 IPv6**：
```yaml
# docker-compose.yml
services:
  npm:
    environment:
      - DISABLE_IPV6=true
    sysctls:
      - net.ipv6.conf.all.disable_ipv6=1
```

2. **或在 Nginx 配置中禁用**：
```nginx
listen 80;
# 不要使用 listen [::]:80;
```


---

## 性能问题

### 问题 16：响应速度慢

**症状**：请求响应时间明显增加

**诊断**：
```bash
# 运行性能测试
wrk -t4 -c100 -d30s http://localhost/

# 监控资源使用
docker stats npm-alpine
```

**可能原因和解决方案**：

1. **Worker 进程数不足**：
```nginx
# 调整 worker 进程数
worker_processes auto;
```

2. **连接数限制**：
```nginx
events {
    worker_connections 4096;
    use epoll;
}
```

3. **缓存未启用**：
```nginx
proxy_cache_path /var/cache/nginx levels=1:2 keys_zone=cache:10m max_size=1g;
```

4. **资源限制**：
```yaml
# docker-compose.yml
services:
  npm:
    deploy:
      resources:
        limits:
          cpus: '2'
          memory: 1G
```

---

### 问题 17：内存使用过高

**症状**：容器内存使用持续增长

**诊断**：
```bash
# 监控内存使用
docker stats npm-alpine

# 检查进程内存
docker exec npm-alpine ps aux --sort=-rss
```

**解决方案**：

1. **限制缓存大小**：
```nginx
proxy_cache_path /var/cache/nginx max_size=500m;
```

2. **调整 worker 进程数**：
```nginx
worker_processes 2;  # 而不是 auto
```

3. **设置内存限制**：
```yaml
services:
  npm:
    deploy:
      resources:
        limits:
          memory: 512M
```

---

## Python/Certbot 问题

### 问题 18：Certbot 命令不存在

**症状**：
```
sh: certbot: not found
```

**原因**：Certbot 未正确安装或 PATH 未设置

**诊断**：
```bash
# 检查 Certbot 是否存在
docker exec npm-alpine which certbot
docker exec npm-alpine ls -la /opt/certbot/bin/certbot
```

**解决方案**：

1. **检查虚拟环境**：
```dockerfile
# 确保 Certbot 在 PATH 中
ENV PATH="/opt/certbot/bin:$PATH"
```

2. **使用完整路径**：
```bash
/opt/certbot/bin/certbot --version
```

---

### 问题 19：Python 包导入错误

**症状**：
```
ImportError: No module named 'cryptography'
```

**原因**：
- 包未安装
- 虚拟环境未激活
- 包针对错误的 Python 版本安装

**解决方案**：

1. **验证包安装**：
```bash
docker exec npm-alpine /opt/certbot/bin/pip list | grep cryptography
```

2. **重新安装包**：
```bash
docker exec npm-alpine /opt/certbot/bin/pip install --force-reinstall cryptography
```

---

## Node.js 问题

### 问题 20：Node.js 原生模块错误

**症状**：
```
Error: Cannot find module '/app/node_modules/bcrypt/lib/binding/napi-v3/bcrypt_lib.node'
```

**原因**：原生模块针对错误的平台编译

**解决方案**：

1. **重新构建原生模块**：
```bash
docker exec npm-alpine npm rebuild
```

2. **在 Alpine 环境中安装**：
```dockerfile
FROM node:25-alpine
RUN apk add --no-cache python3 make g++
RUN npm install
```

---

### 问题 21：npm install 失败

**症状**：
```
gyp ERR! stack Error: EACCES: permission denied
```

**原因**：权限问题或磁盘空间不足

**解决方案**：

1. **检查权限**：
```dockerfile
RUN chown -R node:node /app
USER node
RUN npm install
```

2. **检查磁盘空间**：
```bash
docker exec npm-alpine df -h
```


---

## 权限问题

### 问题 22：文件权限被拒绝

**症状**：
```
Permission denied: /data/nginx/proxy_host/1.conf
```

**原因**：
- 文件所有者不正确
- 目录权限不正确
- SELinux 或 AppArmor 限制

**诊断**：
```bash
# 检查文件权限
docker exec npm-alpine ls -la /data/nginx/proxy_host/

# 检查进程用户
docker exec npm-alpine ps aux | grep nginx
```

**解决方案**：

1. **修复文件所有者**：
```bash
docker exec npm-alpine chown -R root:root /data
```

2. **修复目录权限**：
```bash
docker exec npm-alpine chmod -R 755 /data
```

3. **检查 SELinux**（如果适用）：
```bash
# 在宿主机上
getenforce
# 如果是 Enforcing，可能需要调整策略
```

---

### 问题 23：卷挂载权限问题

**症状**：
```
Cannot write to /data: Read-only file system
```

**原因**：
- 卷以只读模式挂载
- 宿主机目录权限不正确

**解决方案**：

1. **检查挂载选项**：
```yaml
# docker-compose.yml
volumes:
  - npm_data:/data  # 不要使用 :ro
```

2. **检查宿主机权限**（如果使用绑定挂载）：
```bash
# 在宿主机上
ls -la /path/to/host/directory
chmod 755 /path/to/host/directory
```

---

## 调试技巧

### 技巧 1：进入容器调试

```bash
# 使用 sh（Alpine 默认 shell）
docker exec -it npm-alpine sh

# 如果安装了 bash
docker exec -it npm-alpine bash

# 以 root 用户进入
docker exec -it -u root npm-alpine sh
```

### 技巧 2：查看日志

```bash
# 容器日志
docker logs npm-alpine

# 实时查看日志
docker logs -f npm-alpine

# 查看最近 100 行
docker logs --tail 100 npm-alpine

# Nginx 访问日志
docker exec npm-alpine tail -f /var/log/nginx/access.log

# Nginx 错误日志
docker exec npm-alpine tail -f /var/log/nginx/error.log

# NPM 应用日志
docker exec npm-alpine tail -f /data/logs/fallback.log
```

### 技巧 3：检查进程

```bash
# 查看所有进程
docker exec npm-alpine ps aux

# 查看 Nginx 进程
docker exec npm-alpine ps aux | grep nginx

# 查看 s6 服务
docker exec npm-alpine ps aux | grep s6
```

### 技巧 4：测试 Nginx 配置

```bash
# 测试配置语法
docker exec npm-alpine nginx -t

# 查看 Nginx 版本和编译选项
docker exec npm-alpine nginx -V

# 重载 Nginx 配置
docker exec npm-alpine nginx -s reload
```

### 技巧 5：检查网络连接

```bash
# 测试 DNS 解析
docker exec npm-alpine nslookup example.com

# 测试 HTTP 连接
docker exec npm-alpine wget -O- http://example.com

# 如果没有 wget，使用 curl
docker exec npm-alpine curl http://example.com

# 检查端口监听
docker exec npm-alpine netstat -tlnp
```

### 技巧 6：检查包和依赖

```bash
# 列出已安装的包
docker exec npm-alpine apk list --installed

# 搜索包
docker exec npm-alpine apk search libmaxminddb

# 查看包信息
docker exec npm-alpine apk info libmaxminddb

# 检查文件属于哪个包
docker exec npm-alpine apk info --who-owns /usr/lib/libmaxminddb.so.0
```

### 技巧 7：检查动态库依赖

```bash
# 检查二进制文件的依赖
docker exec npm-alpine ldd /usr/sbin/nginx

# 查找缺失的库
docker exec npm-alpine ldd /usr/sbin/nginx | grep "not found"
```

### 技巧 8：性能分析

```bash
# 监控资源使用
docker stats npm-alpine

# 查看磁盘使用
docker exec npm-alpine df -h

# 查看目录大小
docker exec npm-alpine du -sh /data/*

# 查看内存使用
docker exec npm-alpine free -m
```

### 技巧 9：比较 Debian 和 Alpine

```bash
# 比较镜像大小
docker images | grep npm-unified

# 比较包列表
docker exec npm-debian dpkg -l > debian-packages.txt
docker exec npm-alpine apk list --installed > alpine-packages.txt
diff debian-packages.txt alpine-packages.txt
```

### 技巧 10：使用 strace 调试

```bash
# 安装 strace
docker exec npm-alpine apk add --no-cache strace

# 跟踪进程
docker exec npm-alpine strace -p $(pgrep nginx)

# 跟踪命令
docker exec npm-alpine strace nginx -t
```


---

## 常见错误代码

### HTTP 错误代码

| 错误代码 | 可能原因 | 解决方案 |
|---------|---------|---------|
| **502 Bad Gateway** | 后端服务不可达 | 检查后端服务状态和网络连接 |
| **503 Service Unavailable** | Nginx 过载或后端不可用 | 增加 worker 进程或检查后端 |
| **504 Gateway Timeout** | 后端响应超时 | 增加 proxy_read_timeout |
| **413 Request Entity Too Large** | 请求体过大 | 增加 client_max_body_size |
| **400 Bad Request** | 请求格式错误 | 检查客户端请求 |

### Nginx 错误消息

| 错误消息 | 原因 | 解决方案 |
|---------|------|---------|
| `bind() failed` | 端口已被占用或权限不足 | 检查端口占用或使用 capabilities |
| `unknown directive` | 配置语法错误或模块缺失 | 检查配置语法或验证模块存在 |
| `could not open error log file` | 日志目录不存在或权限不足 | 创建目录或修复权限 |
| `host not found` | DNS 解析失败 | 检查 DNS 配置 |

---

## 快速诊断流程

### 容器无法启动

1. **查看容器日志**：
```bash
docker logs npm-alpine
```

2. **检查配置**：
```bash
docker run --rm npm-alpine nginx -t
```

3. **检查权限**：
```bash
docker run --rm npm-alpine ls -la /data
```

4. **检查依赖**：
```bash
docker run --rm npm-alpine ldd /usr/sbin/nginx
```

### 服务运行异常

1. **检查进程**：
```bash
docker exec npm-alpine ps aux
```

2. **查看日志**：
```bash
docker exec npm-alpine tail -f /var/log/nginx/error.log
```

3. **测试配置**：
```bash
docker exec npm-alpine nginx -t
```

4. **检查网络**：
```bash
docker exec npm-alpine netstat -tlnp
```

### 性能问题

1. **监控资源**：
```bash
docker stats npm-alpine
```

2. **检查连接数**：
```bash
docker exec npm-alpine netstat -an | grep ESTABLISHED | wc -l
```

3. **查看 Nginx 状态**：
```bash
curl http://localhost/nginx_status
```

4. **运行性能测试**：
```bash
wrk -t4 -c100 -d30s http://localhost/
```

---

## 获取帮助

### 收集诊断信息

在报告问题时，请提供以下信息：

1. **版本信息**：
```bash
docker exec npm-alpine nginx -v
docker exec npm-alpine certbot --version
docker exec npm-alpine node --version
```

2. **系统信息**：
```bash
docker exec npm-alpine cat /etc/os-release
docker exec npm-alpine uname -a
```

3. **配置信息**：
```bash
docker exec npm-alpine nginx -T
```

4. **日志**：
```bash
docker logs npm-alpine > container.log
docker exec npm-alpine cat /var/log/nginx/error.log > nginx-error.log
```

5. **包列表**：
```bash
docker exec npm-alpine apk list --installed > packages.txt
```

### 支持渠道

- **GitHub Issues**：https://github.com/markd3ng/Nginx-Proxy-Manager-Unified/issues
- **GitHub Discussions**：https://github.com/markd3ng/Nginx-Proxy-Manager-Unified/discussions
- **文档**：https://github.com/markd3ng/Nginx-Proxy-Manager-Unified/wiki

### 相关文档

- **Alpine 迁移文档**：[ALPINE_MIGRATION.md](ALPINE_MIGRATION.md)
- **行为差异文档**：[ALPINE_BEHAVIOR_DIFFERENCES.md](ALPINE_BEHAVIOR_DIFFERENCES.md)
- **镜像标签策略**：[image-tagging-strategy.md](image-tagging-strategy.md)
- **包映射表**：[scripts/package-mappings.json](../scripts/package-mappings.json)

---

## 总结

本故障排除指南涵盖了使用 Alpine Linux 版本时最常见的问题。如果遇到未列出的问题：

1. 查看容器日志
2. 检查 Nginx 配置
3. 验证依赖库
4. 参考行为差异文档
5. 在 GitHub 上搜索类似问题
6. 提交新的 Issue 并提供详细信息

**记住**：大多数问题都与以下几个方面有关：
- C 库差异（glibc vs musl）
- 包名称映射
- Shell 和命令行工具差异
- 权限和路径问题

通过理解这些差异并使用本指南中的调试技巧，您应该能够快速诊断和解决大多数问题。

---

**文档版本**：1.0  
**最后更新**：2026-01-24  
**维护者**：Nginx Proxy Manager Unified Team

