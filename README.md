# CI/CD 供应链安全演示

这是一个完整的 CI/CD 流水线原型，展示如何构建、测试和部署应用，同时实现供应链安全最佳实践。

## 功能特性

✅ **多平台支持**：GitHub Actions 和 Jenkins  
✅ **容器化**：应用打包为 Docker 镜像  
✅ **供应链安全**：SBOM 生成、签名和验证  
✅ **安全扫描**：漏洞扫描和依赖检查  
✅ **可审计**：完整的构建追踪和签名验证  

## 项目结构

```
.
├── app/                    # 示例应用（Node.js）
│   ├── package.json
│   ├── server.js
│   └── Dockerfile
├── .github/
│   └── workflows/
│       └── ci-cd.yml      # GitHub Actions 工作流
├── jenkins/
│   └── Jenkinsfile        # Jenkins 声明式流水线
├── scripts/
│   ├── generate-sbom.sh   # SBOM 生成脚本
│   ├── sign-image.sh      # 镜像签名脚本
│   └── verify-sbom.sh     # SBOM 验证脚本
└── README.md
```

## 快速开始

### 前置要求

- Docker
- Git
- GitHub 账号（用于 GitHub Actions）或 Jenkins 实例
- Syft（SBOM 生成工具）
- Cosign（镜像签名工具）

### 本地测试

1. **构建应用**：
```bash
cd app
docker build -t demo-app:latest .
```

2. **生成 SBOM**：
```bash
./scripts/generate-sbom.sh demo-app:latest
```

3. **运行应用**：
```bash
docker run -p 3000:3000 demo-app:latest
```

访问 http://localhost:3000 查看应用。

### GitHub Actions 使用

1. Fork 此仓库
2. 在仓库设置中配置以下 Secrets：
   - `DOCKER_USERNAME`：Docker Hub 用户名
   - `DOCKER_PASSWORD`：Docker Hub 密码/访问令牌
   - `COSIGN_PRIVATE_KEY`：Cosign 私钥（可选，用于签名）
   - `COSIGN_PASSWORD`：Cosign 密钥密码（可选）

3. 推送代码到 `main` 分支或创建 Pull Request 触发工作流

### Jenkins 使用

1. 在 Jenkins 中创建新的 Pipeline 项目
2. 配置 Pipeline 从 SCM 读取，指向 `jenkins/Jenkinsfile`
3. 配置以下凭据：
   - `docker-hub-credentials`：Docker Hub 凭据
   - `cosign-key`：Cosign 私钥（可选）

4. 运行构建

## 供应链安全实现

### SBOM（软件物料清单）

使用 [Syft](https://github.com/anchore/syft) 生成 SBOM：

```bash
syft packages docker:demo-app:latest -o spdx-json > sbom.json
```

SBOM 包含：
- 所有依赖包及版本
- 许可证信息
- 包来源和校验和
- 符合 SPDX 标准

### 镜像签名

使用 [Cosign](https://github.com/sigstore/cosign) 签名镜像：

```bash
cosign sign --key cosign.key demo-app:latest
```

### 漏洞扫描

使用 [Grype](https://github.com/anchore/grype) 扫描漏洞：

```bash
grype demo-app:latest
```

### 完整流程

```
代码提交 → 构建镜像 → 生成 SBOM → 漏洞扫描 → 签名镜像 → 推送到仓库 → 部署
           ↓           ↓           ↓          ↓
        测试通过    存储 SBOM   检查漏洞   验证签名
```

## 工作流详解

### GitHub Actions 工作流

`.github/workflows/ci-cd.yml` 包含以下步骤：

1. **代码检出**：克隆仓库代码
2. **依赖安装**：安装 Node.js 依赖
3. **单元测试**：运行测试套件
4. **构建镜像**：使用 Docker Buildx 构建多平台镜像
5. **生成 SBOM**：使用 Syft 生成软件物料清单
6. **漏洞扫描**：使用 Grype 扫描已知漏洞
7. **签名镜像**：使用 Cosign 签名（可选）
8. **推送镜像**：推送到 Docker Hub
9. **上传制品**：上传 SBOM 和扫描报告

### Jenkins 流水线

`jenkins/Jenkinsfile` 包含类似的阶段，使用 Jenkins 声明式语法。

## 安全最佳实践

✅ **最小权限原则**：使用只读令牌和最小权限  
✅ **密钥管理**：使用 Secrets 管理敏感信息  
✅ **依赖固定**：锁定依赖版本  
✅ **多阶段构建**：减小镜像体积  
✅ **非 root 用户**：容器以非特权用户运行  
✅ **扫描门禁**：高危漏洞阻止部署  
✅ **签名验证**：部署前验证镜像签名  

## 扩展功能

- **多环境部署**：添加 staging/production 环境
- **回滚机制**：保留历史版本用于快速回滚
- **通知集成**：Slack/Email 通知构建状态
- **合规报告**：生成合规性报告
- **策略执行**：使用 OPA 执行安全策略

## 参考资源

- [SLSA Framework](https://slsa.dev/)
- [Sigstore](https://www.sigstore.dev/)
- [SPDX Specification](https://spdx.dev/)
- [CycloneDX](https://cyclonedx.org/)
- [Supply Chain Levels for Software Artifacts](https://slsa.dev/)

## 许可证

MIT License
