# 贡献指南

感谢你考虑为 Nginx Proxy Manager Unified 做出贡献！

## 📋 目录

- [行为准则](#行为准则)
- [如何贡献](#如何贡献)
- [开发环境设置](#开发环境设置)
- [提交规范](#提交规范)
- [Pull Request 流程](#pull-request-流程)
- [代码规范](#代码规范)
- [测试要求](#测试要求)

## 行为准则

本项目采用 [Contributor Covenant](https://www.contributor-covenant.org/) 行为准则。参与本项目即表示你同意遵守其条款。

## 如何贡献

### 报告 Bug

如果你发现了 bug，请：

1. 检查 [Issues](https://github.com/markd3ng/Nginx-Proxy-Manager-Unified/issues) 确认问题是否已被报告
2. 如果没有，创建一个新 Issue，包含：
   - 清晰的标题和描述
   - 重现步骤
   - 预期行为和实际行为
   - 环境信息（操作系统、Docker 版本等）
   - 相关日志和截图

### 提出新功能

如果你有新功能建议：

1. 先在 [Discussions](https://github.com/markd3ng/Nginx-Proxy-Manager-Unified/discussions) 中讨论
2. 说明功能的用途和价值
3. 如果获得认可，创建一个 Feature Request Issue

### 提交代码

1. Fork 本仓库
2. 创建你的功能分支 (`git checkout -b feature/AmazingFeature`)
3. 提交你的更改 (`git commit -m 'feat: add some AmazingFeature'`)
4. 推送到分支 (`git push origin feature/AmazingFeature`)
5. 创建一个 Pull Request

## 开发环境设置

### 环境要求

- Docker 20.10+
- Docker Buildx
- Git
- 文本编辑器（推荐 VS Code）

### 克隆仓库

```bash
git clone https://github.com/markd3ng/Nginx-Proxy-Manager-Unified.git
cd Nginx-Proxy-Manager-Unified
```

### 本地构建

```bash
# 构建镜像
docker buildx build \
  --build-arg NGINX_VERSION=1.29.4-41 \
  --build-arg NGINX_ENCODED_TAG=nginx-mainline-mk%2F1.29.4-41 \
  --build-arg NPM_VERSION=v2.13.6 \
  --platform linux/amd64 \
  -t npm-unified:local \
  --load .
```

### 本地测试

```bash
# 启动容器
docker-compose up -d

# 查看日志
docker-compose logs -f

# 停止容器
docker-compose down
```

## 提交规范

本项目使用 [Conventional Commits](https://www.conventionalcommits.org/) 规范：

### 提交类型

- `feat`: 新功能
- `fix`: Bug 修复
- `docs`: 文档更新
- `style`: 代码格式（不影响代码运行）
- `refactor`: 重构（既不是新功能也不是 Bug 修复）
- `perf`: 性能优化
- `test`: 测试相关
- `chore`: 构建过程或辅助工具的变动
- `ci`: CI/CD 相关

### 提交示例

```bash
feat: 添加 ARM64 架构支持
fix: 修复容器启动时的权限问题
docs: 更新 README 中的安装说明
refactor: 优化 Dockerfile 多阶段构建
test: 添加 API 端点集成测试
```

### 提交消息格式

```
<type>(<scope>): <subject>

<body>

<footer>
```

示例：

```
feat(docker): 添加 ARM64 架构支持

- 更新 build.yml 工作流
- 添加 ARM64 平台构建配置
- 更新文档说明多架构支持

Closes #123
```

## Pull Request 流程

### 创建 PR 前

1. 确保你的代码遵循项目的代码规范
2. 更新相关文档
3. 添加或更新测试
4. 确保所有测试通过
5. 更新 CHANGELOG.md

### PR 标题

PR 标题应遵循提交规范：

```
feat: 添加新功能描述
fix: 修复问题描述
docs: 文档更新描述
```

### PR 描述

PR 描述应包含：

- **变更内容**：简要说明做了什么
- **变更原因**：为什么要做这个变更
- **测试方法**：如何测试这些变更
- **相关 Issue**：关联的 Issue 编号
- **截图**：如果有 UI 变更，提供截图

### PR 模板

```markdown
## 变更内容
简要描述你的变更

## 变更原因
说明为什么需要这个变更

## 测试方法
- [ ] 本地构建测试
- [ ] 容器启动测试
- [ ] 功能测试

## 相关 Issue
Closes #123

## 截图（如果适用）
```

## 代码规范

### Dockerfile

- 使用多阶段构建
- 最小化层数
- 清理临时文件
- 使用 `.dockerignore`
- 添加适当的注释

### Shell 脚本

- 使用 `#!/bin/bash`
- 添加 `set -e` 错误处理
- 使用有意义的变量名
- 添加注释说明复杂逻辑

### YAML 文件

- 使用 2 空格缩进
- 保持一致的格式
- 添加注释说明关键配置

### Markdown 文档

- 使用中文编写（本项目）
- 保持一致的标题层级
- 使用代码块标注语言
- 添加目录（长文档）

## 测试要求

### 必须测试

1. **构建测试**
   ```bash
   docker buildx build --platform linux/amd64 -t test:local .
   ```

2. **启动测试**
   ```bash
   docker run -d --name test -p 8081:81 test:local
   docker logs test
   ```

3. **功能测试**
   - 访问管理界面
   - 创建测试代理
   - 验证核心功能

### 集成测试

如果修改了核心功能，需要运行完整的集成测试：

```bash
# 触发 GitHub Actions 测试工作流
# 或本地运行测试脚本
```

## 文档更新

如果你的变更影响了用户使用方式，请更新：

- `README.md` - 主要文档
- `CHANGELOG.md` - 变更日志
- 相关的配置示例文件

## 获取帮助

如果你有任何问题：

- 查看 [文档](https://github.com/markd3ng/Nginx-Proxy-Manager-Unified/wiki)
- 在 [Discussions](https://github.com/markd3ng/Nginx-Proxy-Manager-Unified/discussions) 中提问
- 查看现有的 [Issues](https://github.com/markd3ng/Nginx-Proxy-Manager-Unified/issues)

## 许可证

通过贡献代码，你同意你的贡献将在 [MIT License](LICENSE) 下授权。

---

再次感谢你的贡献！🎉
