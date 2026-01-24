# 需求文档

## 简介

本文档规定了 Nginx Proxy Manager Unified 项目中优化 Docker 镜像拉取性能的需求。优化重点是改进层结构、启用压缩以及减少网络传输大小，同时保持所有现有功能和多架构支持。

## 术语表

- **镜像构建器（Image_Builder）**: 从 Dockerfile 指令创建容器镜像的 Docker 构建系统
- **层缓存（Layer_Cache）**: Docker 在镜像拉取期间重用未更改层的机制
- **压缩引擎（Compression_Engine）**: 在构建期间压缩镜像层的组件
- **层分析器（Layer_Analyzer）**: 检查 Dockerfile 层结构并识别优化机会的工具或流程
- **多架构构建器（Multi_Arch_Builder）**: 为多个 CPU 架构（amd64、arm64）创建镜像的构建系统
- **集成测试套件（Integration_Test_Suite）**: 验证镜像功能的现有自动化测试
- **传输大小（Transfer_Size）**: 镜像拉取操作期间通过网络传输的数据总量
- **增量更新（Incremental_Update）**: 仅下载已更改层、重用缓存层的拉取操作

## 需求

### 需求 1：层结构分析

**用户故事：** 作为 DevOps 工程师，我想了解哪些 Dockerfile 层经常变化，以便优化层顺序以获得更好的缓存效果。

#### 验收标准

1. WHEN 层分析器检查 Dockerfile 时，THE 层分析器 SHALL 识别所有创建层的 COPY 和 RUN 指令
2. WHEN 层分析器处理构建历史时，THE 层分析器 SHALL 将每个层分类为稳定（很少变化）或易变（频繁变化）
3. WHEN 层分析器完成分析时，THE 层分析器 SHALL 生成按变化频率排序的层列表报告
4. THE 层分析器 SHALL 识别层之间的依赖关系以确保正确的重新排序

### 需求 2：Dockerfile 层优化

**用户故事：** 作为 DevOps 工程师，我想让 Dockerfile 将稳定层放在易变层之前，以便增量更新需要下载更少的层。

#### 验收标准

1. WHEN 镜像构建器处理优化后的 Dockerfile 时，THE 镜像构建器 SHALL 将依赖安装层放在应用代码层之前
2. WHEN 镜像构建器处理优化后的 Dockerfile 时，THE 镜像构建器 SHALL 将系统包安装层放在语言运行时安装层之前
3. WHEN 应用代码发生变化时，THE 镜像构建器 SHALL 重用所有缓存的依赖和系统层
4. THE 优化后的 Dockerfile SHALL 保持与原始 Dockerfile 相同的最终镜像功能
5. THE 优化后的 Dockerfile SHALL 保留所有现有的构建参数和环境变量

### 需求 3：构建压缩

**用户故事：** 作为 DevOps 工程师，我想在构建期间压缩镜像层，以便减少网络传输大小。

#### 验收标准

1. WHEN 多架构构建器构建镜像时，THE 压缩引擎 SHALL 使用 gzip 压缩每个层
2. WHEN 多架构构建器调用 docker build 时，THE 多架构构建器 SHALL 包含 --compress 标志
3. WHEN 压缩引擎压缩层时，THE 压缩引擎 SHALL 保持层的完整性和正确性
4. THE 压缩后的镜像 SHALL 在功能上与未压缩的镜像完全相同

### 需求 4：大小减少验证

**用户故事：** 作为 DevOps 工程师，我想验证优化是否减少了传输大小，以便确认改进是有效的。

#### 验收标准

1. WHEN 比较优化和原始镜像时，THE 层分析器 SHALL 测量每个镜像的总传输大小
2. WHEN 层分析器计算大小减少时，THE 层分析器 SHALL 报告传输大小的百分比减少
3. THE 优化后的镜像 SHALL 实现相比原始镜像至少 10% 的传输大小减少
4. WHEN 测量增量更新大小时，THE 层分析器 SHALL 验证更改的层比优化前更小

### 需求 5：多架构支持保留

**用户故事：** 作为 DevOps 工程师，我想让优化适用于所有支持的架构，以便所有用户都能从改进的性能中受益。

#### 验收标准

1. WHEN 多架构构建器为 amd64 架构构建时，THE 镜像构建器 SHALL 应用所有层优化
2. WHEN 多架构构建器为 arm64 架构构建时，THE 镜像构建器 SHALL 应用所有层优化
3. THE 多架构构建器 SHALL 生成引用所有架构优化镜像的清单列表
4. WHEN 多架构构建器创建多架构清单时，THE 多架构构建器 SHALL 保留现有的标签策略

### 需求 6：功能等效性

**用户故事：** 作为系统管理员，我想让优化后的镜像行为与原始镜像完全相同，以便在优化过程中不会丢失任何功能。

#### 验收标准

1. WHEN 集成测试套件针对优化后的镜像运行时，THE 集成测试套件 SHALL 通过所有现有测试
2. THE 优化后的镜像 SHALL 暴露与原始镜像相同的端口
3. THE 优化后的镜像 SHALL 包含与原始镜像相同的已安装软件版本
4. THE 优化后的镜像 SHALL 保持与原始镜像相同的文件权限和所有权
5. WHEN 优化后的镜像启动时，THE 优化后的镜像 SHALL 执行与原始镜像相同的入口点和命令

### 需求 7：构建工作流集成

**用户故事：** 作为 DevOps 工程师，我想将压缩和优化集成到 CI/CD 流水线中，以便所有构建都能自动从改进中受益。

#### 验收标准

1. WHEN GitHub Actions 工作流构建镜像时，THE 多架构构建器 SHALL 使用优化后的 Dockerfile
2. WHEN GitHub Actions 工作流调用 docker build 时，THE 工作流 SHALL 包含 --compress 标志
3. THE GitHub Actions 工作流 SHALL 保持现有的缓存配置以加速构建
4. WHEN 工作流完成时，THE 工作流 SHALL 生成与之前相同标签的优化镜像

### 需求 8：验证和报告

**用户故事：** 作为 DevOps 工程师，我想看到比较优化和原始镜像的指标，以便验证优化的有效性。

#### 验收标准

1. WHEN 优化完成时，THE 层分析器 SHALL 生成显示层数量、层大小和总传输大小的对比报告
2. THE 对比报告 SHALL 包含完整拉取和增量更新的优化前后测量值
3. WHEN 生成报告时，THE 报告 SHALL 突出显示哪些具体优化对大小减少做出了贡献
4. THE 报告 SHALL 确认已达到 10-20% 的大小减少目标
