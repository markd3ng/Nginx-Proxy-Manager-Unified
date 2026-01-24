# 需求文档：Alpine Linux 迁移

## 简介

本文档规定了将 Nginx Proxy Manager Unified 项目从基于 Debian 的容器镜像（debian:trixie-slim，约 74MB）迁移到 Alpine Linux（alpine:3.19，约 7MB）的需求。迁移旨在将最终镜像大小减少 100-150MB，同时保持完整功能、兼容性并通过所有现有测试。

## 术语表

- **基础镜像（Base_Image）**: 应用程序构建所基于的基础容器镜像
- **包管理器（Package_Manager）**: 用于安装和管理软件包的系统工具（Debian 使用 apt，Alpine 使用 apk）
- **musl_libc**: Alpine Linux 使用的 C 标准库实现
- **glibc**: Debian 和大多数 Linux 发行版使用的 GNU C 库
- **原生模块（Native_Module）**: 包含已编译 C/C++ 代码并与系统接口交互的 Node.js 模块
- **构建阶段（Build_Stage）**: 多阶段 Dockerfile 中的一个独立阶段
- **镜像层（Image_Layer）**: 容器镜像中的只读文件系统层
- **迁移系统（Migration_System）**: 负责将基于 Debian 的配置转换为基于 Alpine 的配置的完整系统
- **Certbot**: 用于自动获取和续期 SSL/TLS 证书的工具
- **Nginx**: 高性能的 HTTP 服务器和反向代理服务器
- **s6_overlay**: 用于容器初始化和进程监督的工具
- **nginx_builder_ng**: Nginx Proxy Manager Unified 项目的上游项目，负责编译自定义 Nginx 二进制文件
- **上游项目（Upstream_Project）**: 当前项目所依赖的源项目

## 需求

### 需求 1：nginx-builder-ng 上游项目全面评估

**用户故事：** 作为架构师，我希望首先全面评估 nginx-builder-ng 上游项目及其对 Alpine 迁移的影响，以便制定完整的迁移策略。

#### 验收标准

1. THE 迁移系统 SHALL 分析 nginx_builder_ng 项目的完整源代码结构和构建脚本
2. THE 迁移系统 SHALL 识别 nginx_builder_ng 中所有基于 Debian 的依赖项（构建时和运行时）
3. THE 迁移系统 SHALL 评估 nginx_builder_ng 的编译步骤和所需的系统工具
4. THE 迁移系统 SHALL 检查 nginx_builder_ng 编译的 Nginx 二进制文件的动态链接库依赖
5. THE 迁移系统 SHALL 使用 ldd 或等效工具验证二进制文件与 musl libc 的兼容性
6. THE 迁移系统 SHALL 评估 nginx_builder_ng 中包含的所有 Nginx 模块（官方和第三方）的 Alpine 兼容性
7. THE 迁移系统 SHALL 记录 nginx_builder_ng 中需要修改以支持 Alpine 的所有组件
8. IF nginx_builder_ng 的二进制文件不兼容 Alpine，THEN THE 迁移系统 SHALL 提供在 nginx_builder_ng 中创建 Alpine 分支的详细计划
9. THE 迁移系统 SHALL 评估是否可以在 unified 项目中直接重新编译 Nginx 而不修改 nginx_builder_ng
10. THE 迁移系统 SHALL 记录两种方案（修改上游 vs 本地编译）的优缺点和建议

### 需求 2：迁移策略决策

**用户故事：** 作为项目负责人，我希望基于上游项目评估结果制定明确的迁移策略，以便团队知道采用哪种方案。

#### 验收标准

1. WHEN 上游项目评估完成后，THE 迁移系统 SHALL 提供清晰的迁移策略建议
2. IF 上游二进制文件兼容 Alpine，THEN THE 迁移系统 SHALL 建议直接使用现有二进制文件
3. IF 上游二进制文件不兼容但易于修改，THEN THE 迁移系统 SHALL 建议在 nginx_builder_ng 中添加 Alpine 支持
4. IF 上游修改复杂或不可行，THEN THE 迁移系统 SHALL 建议在 unified 项目中本地编译 Nginx
5. THE 迁移系统 SHALL 记录所选策略的实施步骤和时间线

### 需求 3：基础镜像迁移

**用户故事：** 作为 DevOps 工程师，我希望将所有 Dockerfile 阶段从 Debian 迁移到 Alpine，以便容器使用 Alpine Linux 作为基础。

#### 验收标准

1. WHEN 处理 Dockerfile 时，THE 迁移系统 SHALL 将所有 debian:trixie-slim 基础镜像引用替换为 alpine:3.19
2. WHEN 存在多个构建阶段时，THE 迁移系统 SHALL 更新每个阶段的 FROM 指令以使用 Alpine 兼容的基础镜像
3. WHEN 更改基础镜像时，THE 迁移系统 SHALL 保留多阶段构建结构
4. THE 迁移系统 SHALL 支持使用 Alpine 基础镜像的 amd64 和 arm64 架构

### 需求 4：包管理器命令转换

**用户故事：** 作为系统管理员，我希望将所有包安装命令从 apt 转换为 apk，以便可以在 Alpine Linux 上安装软件包。

#### 验收标准

1. WHEN 遇到 apt-get install 命令时，THE 迁移系统 SHALL 将其转换为等效的 apk add 命令
2. WHEN 遇到 apt-get update 命令时，THE 迁移系统 SHALL 将其转换为 apk update
3. WHEN 遇到包清理命令（apt-get clean、rm -rf /var/lib/apt）时，THE 迁移系统 SHALL 将其转换为 Alpine 等效命令（rm -rf /var/cache/apk/*）
4. WHEN apt 使用 --no-install-recommends 标志时，THE 迁移系统 SHALL 为 apk 省略该标志（因为 apk 默认不安装推荐包）
5. WHEN apt-get 使用 -y 标志时，THE 迁移系统 SHALL 在适当的情况下将其转换为 apk 的 --no-cache

### 需求 5：包名称映射

**用户故事：** 作为开发人员，我希望 Debian 包名称自动映射到其 Alpine 等效名称，以便安装正确的软件包。

#### 验收标准

1. WHEN 提供 Debian 包名称时，THE 迁移系统 SHALL 使用预定义的映射表将其映射到相应的 Alpine 包名称
2. WHEN 包没有直接的 Alpine 等效项时，THE 迁移系统 SHALL 识别替代包或编译要求
3. THE 迁移系统 SHALL 映射常见的开发包（build-essential → alpine-sdk，python3-dev → python3-dev）
4. THE 迁移系统 SHALL 映射运行时库（libssl-dev → openssl-dev，libcurl4 → curl-dev）
5. WHEN 包在 Alpine 中不可用时，THE 迁移系统 SHALL 记录缺失的包并建议替代方案

### 需求 6：musl libc 兼容性处理

**用户故事：** 作为软件工程师，我希望识别并调整依赖 glibc 的组件以适配 musl libc，以便应用程序在 Alpine 上正确运行。

#### 验收标准

1. WHEN 存在 Node.js 原生模块时，THE 迁移系统 SHALL 确保它们针对 musl libc 编译
2. WHEN 使用预编译二进制文件时，THE 迁移系统 SHALL 验证它们与 musl libc 兼容或提供 Alpine 兼容的替代方案
3. WHEN 包含 Nginx 二进制文件时，THE 迁移系统 SHALL 验证其动态库依赖项由 Alpine 包满足
4. IF 组件需要 glibc 特定功能，THEN THE 迁移系统 SHALL 记录不兼容性并提供迁移路径

### 需求 7：Node.js 安装和配置

**用户故事：** 作为 Node.js 开发人员，我希望在 Alpine 上正确安装 Node.js 和 npm，以便应用程序可以正确运行和构建。

#### 验收标准

1. THE 迁移系统 SHALL 使用 Alpine 的 nodejs 包或官方 Node.js Alpine 镜像安装 Node.js
2. WHEN 安装 npm 包时，THE 迁移系统 SHALL 确保构建工具可用（python3、make、g++）
3. WHEN 构建原生模块时，THE 迁移系统 SHALL 安装所需的 Alpine 开发包
4. THE 迁移系统 SHALL 验证安装后 npm/yarn 命令成功执行
5. WHEN node_modules 包含原生绑定时，THE 迁移系统 SHALL 确保它们针对 musl libc 编译

### 需求 8：Python 和 Certbot 安装

**用户故事：** 作为安全管理员，我希望在 Alpine 上正确安装 Python 和 Certbot，以便 SSL 证书管理功能正常工作。

#### 验收标准

1. THE 迁移系统 SHALL 使用 Alpine 的 python3 包安装 Python 3
2. THE 迁移系统 SHALL 使用 Alpine 的 py3-pip 包安装 pip
3. WHEN 安装 Certbot 时，THE 迁移系统 SHALL 安装 cryptography 包的编译依赖项（gcc、musl-dev、libffi-dev、openssl-dev）
4. WHEN 通过 pip 安装 Certbot 时，THE 迁移系统 SHALL 验证安装无错误完成
5. THE 迁移系统 SHALL 确保 Certbot 可以成功请求和续期 SSL 证书

### 需求 9：系统工具和实用程序迁移

**用户故事：** 作为系统操作员，我希望所有必需的系统工具在 Alpine 上可用，以便脚本和操作正常运行。

#### 验收标准

1. THE 迁移系统 SHALL 在 shell 脚本需要 bash 特定功能时安装 bash
2. THE 迁移系统 SHALL 根据需要安装 curl、wget 或等效工具
3. THE 迁移系统 SHALL 安装 openssl 用于 SSL/TLS 操作
4. THE 迁移系统 SHALL 确保 s6_overlay 与 Alpine Linux 兼容
5. WHEN 调用系统实用程序时，THE 迁移系统 SHALL 验证它们在 Alpine 中存在或提供替代方案

### 需求 10：Nginx 二进制兼容性和编译策略

**用户故事：** 作为代理管理员，我希望 Nginx 二进制文件在 Alpine 上正确运行，以便保持代理功能。

#### 验收标准

1. WHEN 使用来自 nginx_builder_ng 的预编译 Nginx 二进制文件时，THE 迁移系统 SHALL 验证所有动态库依赖项在 Alpine 中可用
2. IF 预编译的 Nginx 二进制文件不兼容，THEN THE 迁移系统 SHALL 在 unified 项目的 Dockerfile 中从源代码编译 Nginx
3. WHEN 在 Alpine 上编译 Nginx 时，THE 迁移系统 SHALL 使用 Alpine 的构建工具链（alpine-sdk、gcc、musl-dev）
4. THE 迁移系统 SHALL 验证 Nginx 成功启动并提供请求服务
5. THE 迁移系统 SHALL 确保所有 Nginx 模块（包括自定义模块）在 Alpine 上正常运行
6. WHEN 处理 Nginx 配置文件时，THE 迁移系统 SHALL 验证它们与基于 Alpine 的 Nginx 兼容

### 需求 11：镜像大小缩减验证

**用户故事：** 作为 DevOps 工程师，我希望验证镜像大小缩减达到目标，以便迁移实现其主要目标。

#### 验收标准

1. WHEN 构建基于 Alpine 的镜像时，THE 迁移系统 SHALL 测量最终镜像大小
2. THE 迁移系统 SHALL 将 Alpine 镜像大小与原始 Debian 镜像大小进行比较
3. THE 迁移系统 SHALL 验证大小缩减至少为 100MB
4. THE 迁移系统 SHALL 报告实际实现的大小缩减
5. IF 大小缩减少于 100MB，THEN THE 迁移系统 SHALL 识别进一步优化的机会

### 需求 12：功能测试和验证

**用户故事：** 作为质量保证工程师，我希望所有现有测试在基于 Alpine 的镜像上通过，以便保留功能。

#### 验收标准

1. WHEN 构建基于 Alpine 的镜像时，THE 迁移系统 SHALL 执行完整的集成测试套件
2. THE 迁移系统 SHALL 验证所有代理功能测试通过
3. THE 迁移系统 SHALL 验证所有 SSL 证书管理测试通过
4. THE 迁移系统 SHALL 验证所有身份验证和授权测试通过
5. THE 迁移系统 SHALL 验证多架构构建（amd64、arm64）成功并通过测试

### 需求 13：构建流程集成

**用户故事：** 作为 CI/CD 工程师，我希望将 Alpine 迁移集成到构建管道中，以便自动构建镜像。

#### 验收标准

1. WHEN GitHub Actions 工作流运行时，THE 迁移系统 SHALL 成功构建基于 Alpine 的镜像
2. THE 迁移系统 SHALL 保持与现有构建参数和参数的兼容性
3. THE 迁移系统 SHALL 生成多架构镜像（amd64、arm64）
4. WHEN 发生构建失败时，THE 迁移系统 SHALL 提供清晰的错误消息
5. THE 迁移系统 SHALL 在合理的时间限制内完成构建（不超过 Debian 构建时间的 20%）

### 需求 14：回滚和恢复

**用户故事：** 作为发布管理员，我希望有清晰的回滚程序，以便在出现关键问题时可以恢复到 Debian。

#### 验收标准

1. THE 迁移系统 SHALL 将原始基于 Debian 的 Dockerfile 保留为备份
2. THE 迁移系统 SHALL 记录回滚程序
3. WHEN 启动回滚时，THE 迁移系统 SHALL 恢复基于 Debian 的配置
4. THE 迁移系统 SHALL 将基于 Alpine 的镜像与基于 Debian 的镜像明确标记区分
5. THE 迁移系统 SHALL 允许在过渡期间并行部署 Debian 和 Alpine 版本

### 需求 15：文档和知识转移

**用户故事：** 作为团队成员，我希望有全面的迁移文档，以便我可以理解和维护基于 Alpine 的系统。

#### 验收标准

1. THE 迁移系统 SHALL 在参考表中记录所有包名称映射
2. THE 迁移系统 SHALL 记录遇到的所有兼容性问题及其解决方案
3. THE 迁移系统 SHALL 记录 Debian 和 Alpine 版本之间的行为差异
4. THE 迁移系统 SHALL 提供常见 Alpine 特定问题的故障排除指南
5. THE 迁移系统 SHALL 记录性能特征以及与 Debian 版本的任何差异

### 需求 16：性能验证

**用户故事：** 作为性能工程师，我希望验证基于 Alpine 的镜像性能与 Debian 版本相当，以便不降低用户体验。

#### 验收标准

1. WHEN 运行性能基准测试时，THE 迁移系统 SHALL 测量请求吞吐量
2. THE 迁移系统 SHALL 测量典型操作的响应延迟
3. THE 迁移系统 SHALL 将 Alpine 性能指标与 Debian 基线指标进行比较
4. THE 迁移系统 SHALL 验证内存使用在可接受范围内
5. IF 性能下降超过 10%，THEN THE 迁移系统 SHALL 识别原因并提供优化建议

### 需求 17：安全态势维护

**用户故事：** 作为安全工程师，我希望确保基于 Alpine 的镜像保持或改善安全态势，以便系统保持安全。

#### 验收标准

1. THE 迁移系统 SHALL 验证所有安全关键包已安装并保持最新
2. THE 迁移系统 SHALL 确保 SSL/TLS 功能按照当前安全标准运行
3. THE 迁移系统 SHALL 验证 Alpine 迁移不会引入额外的攻击面
4. THE 迁移系统 SHALL 记录 Debian 和 Alpine 之间任何与安全相关的差异
5. THE 迁移系统 SHALL 确保漏洞扫描工具与基于 Alpine 的镜像正常工作
