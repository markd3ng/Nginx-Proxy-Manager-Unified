# 安全政策

## 支持的版本

我们为以下版本提供安全更新：

| 版本 | 支持状态 |
| --- | --- |
| 2.13.6-unified | :white_check_mark: |
| 2.0.0-unified | :x: |
| < 2.0.0 | :x: |

## 报告安全漏洞

我们非常重视安全问题。如果你发现了安全漏洞，请**不要**公开披露。

### 报告流程

1. **私密报告**
   - 通过 GitHub Security Advisories 报告：[报告漏洞](https://github.com/markd3ng/Nginx-Proxy-Manager-Unified/security/advisories/new)
   - 或发送邮件至：markdeng@duck.com

2. **包含信息**
   - 漏洞描述
   - 重现步骤
   - 影响范围
   - 可能的修复方案（如果有）
   - 你的联系方式

3. **响应时间**
   - 我们会在 48 小时内确认收到报告
   - 在 7 天内提供初步评估
   - 根据严重程度，在 30 天内发布修复

### 安全更新通知

- 关注 [GitHub Releases](https://github.com/markd3ng/Nginx-Proxy-Manager-Unified/releases)
- 订阅 [Security Advisories](https://github.com/markd3ng/Nginx-Proxy-Manager-Unified/security/advisories)
- 查看 [CHANGELOG.md](CHANGELOG.md)

## 安全最佳实践

### 部署建议

1. **使用最新版本**
   ```bash
   docker pull ghcr.io/markd3ng/nginx-proxy-manager-unified:latest
   ```

2. **限制管理界面访问**
   - 不要将管理端口（81）暴露到公网
   - 使用防火墙限制访问
   - 考虑使用 VPN 或跳板机

3. **强密码策略**
   - 首次登录后立即修改默认密码
   - 使用强密码（至少 12 位，包含大小写字母、数字、特殊字符）
   - 定期更换密码

4. **SSL/TLS 配置**
   - 启用 HTTPS
   - 使用 Let's Encrypt 自动证书
   - 启用 HSTS
   - 禁用过时的 TLS 版本

5. **定期更新**
   - 订阅更新通知
   - 定期检查新版本
   - 及时应用安全补丁

6. **备份策略**
   - 定期备份 `/data` 目录
   - 备份 SSL 证书
   - 测试恢复流程

7. **监控和日志**
   - 启用访问日志
   - 监控异常访问
   - 设置告警机制

### 容器安全

1. **最小权限原则**
   - 不要以 root 用户运行容器
   - 使用 `--read-only` 标志（如果可能）
   - 限制容器资源

2. **网络隔离**
   - 使用 Docker 网络隔离
   - 限制容器间通信
   - 使用防火墙规则

3. **镜像验证**
   - 使用官方镜像
   - 验证镜像签名
   - 定期扫描漏洞

### 已知安全问题

#### 已修复

- **error_log off 语法错误** (v2.13.6-unified)
  - 影响：可能导致代理创建失败
  - 修复：将 `error_log off;` 替换为 `error_log /dev/null;`
  - 状态：已修复

#### 当前无已知安全问题

## 依赖安全

本项目依赖以下组件，我们会持续关注其安全更新：

- **Nginx**: 使用最新 mainline 版本
- **Node.js**: 使用 LTS 版本
- **OpenSSL**: 使用 3.x 版本
- **Certbot**: 使用最新稳定版本

## 安全审计

我们欢迎安全研究人员对本项目进行安全审计。如果你发现了问题，请按照上述流程报告。

## 致谢

我们感谢以下安全研究人员的贡献：

- （待添加）

## 联系方式

- **安全问题**：markdeng@duck.com
- **一般问题**：[GitHub Issues](https://github.com/markd3ng/Nginx-Proxy-Manager-Unified/issues)
- **讨论**：[GitHub Discussions](https://github.com/markd3ng/Nginx-Proxy-Manager-Unified/discussions)

---

最后更新：2026-01-23
