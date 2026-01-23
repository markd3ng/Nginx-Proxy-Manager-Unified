# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [2.13.6-unified] - 2026-01-23

### Added
- 完整的集成测试套件
  - 容器健康检查
  - Nginx 模块验证（20+ 模块）
  - NPM API 功能测试（9个核心端点）
  - 代理创建功能测试
  - 容器稳定性测试
- 自动化 CI/CD 流程
  - 多架构构建支持（AMD64）
  - 自动版本解析
  - GitHub Actions 缓存优化
- 测试报告生成
  - Markdown 格式报告
  - GitHub Actions Summary 集成
  - Artifacts 自动上传
- Docker Compose 示例文件
- 完整的项目文档
  - 中文 README
  - MIT 许可证
  - CHANGELOG

### Fixed
- **关键修复**: `error_log off;` 语法错误
  - 将 `error_log off;` 替换为 `error_log /dev/null;`
  - 修复代理创建时的 nginx test 失败问题
- Nginx 二进制验证测试
  - 改为验证 `nginx -v` 输出而非 HTTP 响应头
  - 避免 `server_tokens off` 配置的影响
- 测试报告 Markdown 表格渲染
  - 为模块测试和 API 测试结果添加表格头
  - 确保 Markdown 表格正确显示
- Git 清理错误
  - 添加 `clean: false` 避免 checkout 清理冲突
  - 清理 Git 临时文件和权限问题

### Changed
- 优化测试工作流
  - 参考原版 NPM 测试策略
  - 简化进程检测逻辑
  - 使用功能性测试替代复杂的进程检测
  - 减少测试步骤和条件依赖
- 优化容器启动检测
  - 动态等待 API 就绪（最多 180 秒）
  - 直接检查 API 端点而非进程状态
- 移除冗余功能
  - 移除 Issue 评论发布步骤（权限问题）
  - 测试报告通过 Summary 和 Artifacts 提供

### Removed
- 移除不必要的进程检测步骤
- 移除过度复杂的诊断逻辑
- 移除 Issue 评论功能（避免权限冲突）

## [2.0.0-unified] - 2026-01-15

### Added
- 统一构建架构
  - 多阶段 Docker 构建
  - 集成 Nginx 编译和 NPM 应用
- 自动同步官方 NPM 代码
- 预编译 Nginx 二进制文件集成
- 多架构支持（AMD64/ARM64）

### Changed
- 从分散的多仓库迁移到统一仓库
- 优化镜像体积（约 600-800MB）
- 改进构建缓存策略

[Unreleased]: https://github.com/markd3ng/Nginx-Proxy-Manager-Unified/compare/v2.13.6-unified...HEAD
[2.13.6-unified]: https://github.com/markd3ng/Nginx-Proxy-Manager-Unified/compare/v2.0.0-unified...v2.13.6-unified
[2.0.0-unified]: https://github.com/markd3ng/Nginx-Proxy-Manager-Unified/releases/tag/v2.0.0-unified
