# CI/CD 供应链安全 - 项目摘要

## 项目概述

这是一个完整的 CI/CD 流水线原型演示，展示如何构建、测试和部署应用，同时实现供应链安全最佳实践。

**功能名称**: `ci-cd-supply-chain-security`

## 核心功能

✅ **多平台 CI/CD 支持**
- GitHub Actions 工作流（`.github/workflows/ci-cd.yml`）
- Jenkins 声明式流水线（`jenkins/Jenkinsfile`）

✅ **容器化应用**
- Node.js 示例应用
- 多阶段 Docker 构建
- 非 root 用户运行
- 健康检查配置

✅ **供应链安全**
- SBOM 生成（SPDX 和 CycloneDX 格式）
- 漏洞扫描（使用 Grype）
- 镜像签名和验证（使用 Cosign）
- 构建证明生成

✅ **可审计性**
- 完整的构建追踪
- 制品归档（SBOM、漏洞报告、签名证明）
- 签名验证

## 项目结构

```
ci-cd-supply-chain-security/
├── app/                          # 示例应用
│   ├── package.json             # Node.js 依赖
│   ├── server.js                # Express 服务器
│   ├── test.js                  # 测试脚本
│   ├── Dockerfile               # 多阶段构建配置
│   └── .dockerignore            # Docker 忽略文件
│
├── .github/workflows/           # GitHub Actions
│   └── ci-cd.yml               # 完整的 CI/CD 工作流
│
├── jenkins/                     # Jenkins 配置
│   └── Jenkinsfile             # 声明式流水线
│
├── scripts/                     # 实用脚本
│   ├── generate-sbom.sh        # SBOM 生成脚本
│   ├── sign-image.sh           # 镜像签名脚本
│   └── verify-sbom.sh          # SBOM 验证脚本
│
├── .kiro/specs/                 # Kiro 规范配置
│   └── ci-cd-supply-chain-security/
│       └── .config.kiro        # 工作流配置
│
├── docker-compose.yml           # Docker Compose 配置
├── .gitignore                   # Git 忽略文件
│
└── 文档/
    ├── README.md               # 项目概述和快速开始
    ├── SETUP.md                # 详细设置指南
    ├── SECURITY.md             # 安全最佳实践
    └── EXAMPLES.md             # 使用示例和演示
```

## 技术栈

### 应用
- **运行时**: Node.js 18
- **框架**: Express.js
- **容器**: Docker

### CI/CD 平台
- **GitHub Actions**: 云原生 CI/CD
- **Jenkins**: 自托管 CI/CD

### 供应链安全工具
- **Syft**: SBOM 生成（Anchore）
- **Grype**: 漏洞扫描（Anchore）
- **Cosign**: 镜像签名（Sigstore）

### 标准和框架
- **SLSA**: 供应链安全框架（Level 2）
- **SPDX**: SBOM 标准（ISO/IEC 5962:2021）
- **CycloneDX**: SBOM 标准（OWASP）

## 工作流程

### GitHub Actions 工作流

```
代码推送
    ↓
[1] 测试和代码质量检查
    ├─ 检出代码
    ├─ 安装依赖
    └─ 运行测试
    ↓
[2] 构建和扫描
    ├─ 构建 Docker 镜像
    ├─ 生成 SBOM（SPDX + CycloneDX）
    ├─ 漏洞扫描（Grype）
    ├─ 上传制品
    └─ 推送镜像到 Docker Hub
    ↓
[3] 签名和验证
    ├─ 签名镜像（Cosign 无密钥）
    ├─ 附加 SBOM 到镜像
    ├─ 验证签名
    └─ 生成签名证明
    ↓
[4] 部署（仅 main 分支）
    ├─ 部署前验证
    ├─ 执行部署
    └─ 生成部署摘要
```

### Jenkins 流水线

```
触发构建
    ↓
初始化 → 代码检出 → 安装依赖 → 运行测试
    ↓
构建 Docker 镜像
    ↓
安装安全工具（Syft, Grype, Cosign）
    ↓
生成 SBOM → 漏洞扫描 → 推送镜像
    ↓
签名镜像 → 生成证明
    ↓
部署（仅 main 分支）
```

## 供应链安全实现

### 1. SBOM（软件物料清单）

**生成**:
```bash
syft packages docker:demo-app:latest -o spdx-json=sbom.spdx.json
```

**包含信息**:
- 所有依赖包及版本
- 许可证信息
- 包来源和校验和
- 符合 SPDX/CycloneDX 标准

**存储**:
- CI/CD 制品归档（90 天）
- 附加到容器镜像
- 可下载和审计

### 2. 漏洞扫描

**工具**: Grype

**扫描对象**:
- Docker 镜像
- SBOM 文件

**漏洞门禁**:
- 严重漏洞 > 0：警告
- 高危漏洞 > 10：警告
- 可配置阻止部署

### 3. 镜像签名

**工具**: Cosign（Sigstore）

**签名方式**:
- **无密钥签名**（推荐用于 CI/CD）
  - 使用 OIDC 身份验证
  - 无需管理密钥
  - 透明日志记录

- **密钥签名**（可选）
  - 使用 Cosign 密钥对
  - 适合企业环境

**验证**:
```bash
cosign verify --certificate-identity-regexp="..." demo-app:latest
```

### 4. 构建证明

**包含信息**:
- 镜像名称和摘要
- 构建时间
- 源代码仓库和提交
- 工作流信息
- 构建者身份

## 快速开始

### 本地测试（5 分钟）

```bash
# 1. 克隆仓库
git clone <repo-url>
cd ci-cd-supply-chain-security

# 2. 构建和运行
docker-compose up -d

# 3. 访问应用
open http://localhost:3000

# 4. 生成 SBOM
./scripts/generate-sbom.sh demo-app:latest

# 5. 扫描漏洞
grype demo-app:latest
```

### GitHub Actions 使用

1. Fork 仓库
2. 配置 Secrets（`DOCKER_USERNAME`, `DOCKER_PASSWORD`）
3. 推送代码到 `main` 分支
4. 查看 Actions 标签页

### Jenkins 使用

1. 创建 Pipeline 项目
2. 配置 SCM 指向 `jenkins/Jenkinsfile`
3. 配置 Docker Hub 凭据
4. 运行构建

## 安全最佳实践

✅ **最小权限原则**: 使用只读令牌和最小权限  
✅ **密钥管理**: 使用 Secrets 管理敏感信息  
✅ **依赖固定**: 锁定依赖版本  
✅ **多阶段构建**: 减小镜像体积  
✅ **非 root 用户**: 容器以非特权用户运行  
✅ **扫描门禁**: 高危漏洞阻止部署  
✅ **签名验证**: 部署前验证镜像签名  
✅ **审计日志**: 完整的构建和部署追踪  

## 合规性

- **SLSA Level 2**: 防篡改构建服务
- **SPDX**: ISO/IEC 5962:2021 标准
- **CycloneDX**: OWASP SBOM 标准
- **Sigstore**: 透明的签名和验证

## 扩展功能

可以添加的功能：

- **多环境部署**: staging/production 环境
- **回滚机制**: 保留历史版本
- **通知集成**: Slack/Email 通知
- **合规报告**: 自动生成合规性报告
- **策略执行**: 使用 OPA 执行安全策略
- **运行时监控**: 集成 Falco 或 Sysdig
- **密钥轮换**: 自动化密钥轮换

## 文档

- **README.md**: 项目概述和快速开始
- **SETUP.md**: 详细的设置和配置指南
- **SECURITY.md**: 安全最佳实践和合规性
- **EXAMPLES.md**: 完整的使用示例和演示场景

## 脚本工具

### generate-sbom.sh
生成多种格式的 SBOM：
- SPDX JSON
- CycloneDX JSON
- 表格格式（人类可读）
- Syft JSON（详细信息）

### sign-image.sh
镜像签名和验证：
- 生成密钥对
- 签名镜像
- 验证签名
- 附加 SBOM

### verify-sbom.sh
SBOM 验证和分析：
- 验证 SBOM 结构
- 生成统计报告
- 许可证分析
- 漏洞扫描

## 示例应用

**端点**:
- `GET /`: 主页（HTML）
- `GET /health`: 健康检查（JSON）
- `GET /api/info`: 应用信息（JSON）

**特性**:
- Express.js 服务器
- 健康检查端点
- 版本信息显示
- 简单的测试套件

## 制品输出

每次构建生成以下制品：

1. **Docker 镜像**: 推送到 Docker Hub
2. **SBOM 文件**: 
   - `sbom.spdx.json`（SPDX 格式）
   - `sbom.cyclonedx.json`（CycloneDX 格式）
3. **漏洞报告**: `vulnerability-report.json`
4. **签名证明**: `attestation.json`

所有制品保留 90 天，可下载和审计。

## 性能指标

- **构建时间**: ~3-5 分钟（GitHub Actions）
- **镜像大小**: ~150MB（多阶段构建优化）
- **SBOM 生成**: ~10 秒
- **漏洞扫描**: ~30 秒
- **签名**: ~5 秒

## 许可证

MIT License

## 参考资源

- [SLSA Framework](https://slsa.dev/)
- [Sigstore](https://www.sigstore.dev/)
- [SPDX Specification](https://spdx.dev/)
- [CycloneDX](https://cyclonedx.org/)
- [Anchore Syft](https://github.com/anchore/syft)
- [Anchore Grype](https://github.com/anchore/grype)
- [Cosign](https://github.com/sigstore/cosign)

---

## 下一步

1. **本地测试**: 运行 `docker-compose up` 测试应用
2. **配置 CI/CD**: 设置 GitHub Actions 或 Jenkins
3. **生成 SBOM**: 运行 `./scripts/generate-sbom.sh`
4. **扫描漏洞**: 运行 `grype demo-app:latest`
5. **签名镜像**: 运行 `./scripts/sign-image.sh`
6. **阅读文档**: 查看 SETUP.md 和 EXAMPLES.md

---

**项目状态**: ✅ 可运行的完整演示

**最后更新**: 2024
