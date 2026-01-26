# 脚本工具集

本目录包含用于构建、测试和验证 Nginx Proxy Manager Unified 项目的实用脚本。

## 📁 脚本分类

### 🏗️ 构建和分析
- `build-alpine-test.ps1` - Alpine 版本构建测试
- `analyze-image-layers.ps1` - Docker 镜像层分析
- `measure-image-size.ps1` - 镜像大小测量和对比

### 🧪 功能测试
- `test-basic-functionality.ps1` - 基础功能测试
- `test-core-functionality.ps1` - 核心功能测试
- `test-integration.ps1` - 集成测试
- `test-multi-arch.ps1` - 多架构测试
- `test-nginx-binary.ps1` - Nginx 二进制测试
- `test-s6-overlay.ps1` - s6-overlay 服务测试
- `test-certbot.ps1` - Certbot 证书管理测试

### 🔒 安全测试
- `run-security-tests.ps1` - 安全测试套件
- `run-security-scan.ps1` - 安全扫描
- `verify-security-packages.ps1` - 安全包验证
- `verify-ssl-tls.ps1` - SSL/TLS 配置验证

### ⚡ 性能测试
- `run-performance-tests.ps1` - 性能测试套件

### 🔧 验证工具
- `verify-alpine-nginx.ps1` - Alpine Nginx 验证
- `verify-alpine-nginx.sh` - Alpine Nginx 验证（Bash 版本）
- `validate-cicd-pipeline.ps1` - CI/CD 流水线验证

## 📋 配置文件

- `package-mappings.json` - Debian 到 Alpine 包名映射表

## 🚀 使用方法

### Windows PowerShell
```powershell
# 运行基础功能测试
.\scripts\test-basic-functionality.ps1

# 运行完整的集成测试
.\scripts\test-integration.ps1

# 测量镜像大小
.\scripts\measure-image-size.ps1

# 运行性能测试
.\scripts\run-performance-tests.ps1

# 运行安全测试
.\scripts\run-security-tests.ps1
```

### Linux/macOS
```bash
# 验证 Alpine Nginx
./scripts/verify-alpine-nginx.sh
```

## 📖 主要脚本说明

### 镜像大小测量
```powershell
# 测量和对比 Debian vs Alpine 镜像大小
.\scripts\measure-image-size.ps1 -DebianImageTag "npm:debian" -AlpineImageTag "npm:alpine"

# 分析镜像层，找出优化机会
.\scripts\analyze-image-layers.ps1 -ImageTag "npm-unified:alpine"
```

### 性能测试
```powershell
# 运行完整的性能基准测试
.\scripts\run-performance-tests.ps1 -Duration 60 -Connections 200

# 对比 Debian 和 Alpine 性能
.\scripts\run-performance-tests.ps1 -DebianImageTag "npm:debian" -AlpineImageTag "npm:alpine"
```

### 安全测试
```powershell
# 运行完整的安全测试套件
.\scripts\run-security-tests.ps1

# 运行漏洞扫描
.\scripts\run-security-scan.ps1 -AlpineImage "npm-unified:alpine"

# 验证 SSL/TLS 配置
.\scripts\verify-ssl-tls.ps1 -ImageName "npm-unified:alpine"
```

### 多架构测试
```powershell
# 测试所有架构（amd64 + arm64）
.\scripts\test-multi-arch.ps1

# 快速测试模式
.\scripts\test-multi-arch.ps1 -QuickTest

# 测试特定架构
.\scripts\test-multi-arch.ps1 -Architecture amd64
```

## 📖 相关文档

- [Alpine 迁移文档](../docs/ALPINE_MIGRATION.md)
- [故障排除指南](../docs/ALPINE_TROUBLESHOOTING.md)
- [镜像标签策略](../docs/image-tagging-strategy.md)

## ⚠️ 注意事项

1. **权限要求**：某些脚本需要管理员权限或 Docker 访问权限
2. **依赖检查**：运行前请确保安装了必要的依赖（Docker、PowerShell 等）
3. **网络要求**：部分测试需要网络连接来拉取镜像或访问外部服务
4. **测试环境**：建议在测试环境中运行，避免影响生产环境

## 🔄 常用工作流

### 完整的镜像对比测试
```powershell
# 1. 构建两个版本的镜像
docker build -f Dockerfile.debian-backup -t npm-unified:debian .
docker build -t npm-unified:alpine .

# 2. 测量镜像大小差异
.\scripts\measure-image-size.ps1

# 3. 运行性能对比测试
.\scripts\run-performance-tests.ps1

# 4. 运行安全对比测试
.\scripts\run-security-tests.ps1

# 5. 验证功能完整性
.\scripts\test-core-functionality.ps1 -ImageTag "npm-unified:alpine"
```

### 快速验证流程
```powershell
# 基础功能验证
.\scripts\test-basic-functionality.ps1 -ImageTag "npm-unified:alpine"

# 多架构快速测试
.\scripts\test-multi-arch.ps1 -QuickTest

# Alpine Nginx 验证
.\scripts\verify-alpine-nginx.ps1
```

## 📊 退出代码

大多数脚本遵循以下约定：
- `0` - 成功
- `1` - 错误或失败
- `2` - 目标/验证未达到（用于测量脚本）

## 🤝 贡献

如果您发现脚本问题或有改进建议，请提交 Issue 或 Pull Request。

添加新脚本时请：
1. 使用 PowerShell 以确保 Windows 兼容性
2. 包含参数文档
3. 实现适当的错误处理
4. 返回适当的退出代码
5. 更新此 README