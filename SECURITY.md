# 安全最佳实践

本文档描述了 CI/CD 供应链安全的最佳实践和安全考虑。

## 供应链安全概述

### SLSA 框架

本项目遵循 [SLSA](https://slsa.dev/) 框架，实现了 SLSA Level 2 的要求：

- ✅ 文档化构建过程
- ✅ 防篡改构建服务
- ✅ 生成构建证明
- ✅ SBOM 生成和管理

### 核心原则

1. **可追溯性**: 每个制品都可以追溯到源代码
2. **完整性**: 确保制品未被篡改
3. **可验证性**: 任何人都可以验证制品的真实性
4. **透明性**: 构建过程和依赖关系公开透明

---

## SBOM 管理

### 生成 SBOM

使用 Syft 生成多种格式的 SBOM：

```bash
# SPDX 格式（ISO 标准）
syft packages docker:demo-app:latest -o spdx-json=sbom.spdx.json

# CycloneDX 格式（OWASP 标准）
syft packages docker:demo-app:latest -o cyclonedx-json=sbom.cyclonedx.json
```

### SBOM 存储

- CI/CD 制品归档（保留 90 天）
- 附加到容器镜像
- 存储在制品仓库

---

## 镜像签名和验证

### 使用 Cosign 签名

```bash
# 生成密钥对
cosign generate-key-pair

# 签名镜像
cosign sign --key cosign.key demo-app:latest

# 验证签名
cosign verify --key cosign.pub demo-app:latest
```

### 无密钥签名（推荐用于 CI/CD）

GitHub Actions 支持使用 Sigstore 的无密钥签名：

```bash
# 自动使用 OIDC 身份
cosign sign demo-app:latest
```

---

## 漏洞管理

### 扫描策略

- **构建时扫描**: 每次构建都扫描
- **定期扫描**: 每日扫描已部署的镜像
- **漏洞门禁**: 严重漏洞阻止部署

### 使用 Grype 扫描

```bash
# 扫描镜像
grype demo-app:latest

# 扫描 SBOM
grype sbom:sbom.spdx.json

# 设置严重性阈值
grype demo-app:latest --fail-on critical
```

---

## 密钥管理

### 最佳实践

1. **不要在代码中硬编码密钥**
2. **使用密钥管理服务**（如 AWS KMS、HashiCorp Vault）
3. **定期轮换密钥**
4. **最小权限原则**
5. **审计密钥访问**

### GitHub Secrets

- 使用 GitHub Secrets 存储敏感信息
- 不要在日志中打印 Secrets
- 使用环境保护规则

### Jenkins 凭据

- 使用 Jenkins Credentials Plugin
- 限制凭据访问范围
- 启用审计日志

---

## 访问控制

### 分支保护

- 要求 Pull Request 审查
- 要求状态检查通过
- 限制谁可以推送到主分支
- 要求签名提交

### 环境保护

- 生产环境需要审批
- 限制部署者
- 设置部署窗口

---

## 审计和合规

### 审计日志

记录以下事件：
- 构建触发
- 镜像推送
- 签名操作
- 部署活动

### 合规要求

- **SOC 2**: 访问控制、变更管理
- **ISO 27001**: 信息安全管理
- **PCI DSS**: 安全开发生命周期

---

## 安全检查清单

### 构建阶段

- [ ] 使用固定版本的依赖
- [ ] 扫描依赖漏洞
- [ ] 运行安全测试
- [ ] 生成 SBOM
- [ ] 使用多阶段构建
- [ ] 以非 root 用户运行

### 发布阶段

- [ ] 签名镜像
- [ ] 附加 SBOM
- [ ] 扫描最终镜像
- [ ] 生成构建证明
- [ ] 归档所有制品

### 部署阶段

- [ ] 验证镜像签名
- [ ] 检查 SBOM
- [ ] 确认无高危漏洞
- [ ] 记录部署事件
- [ ] 监控运行时行为

---

## 参考资源

- [SLSA Framework](https://slsa.dev/)
- [Sigstore](https://www.sigstore.dev/)
- [SPDX Specification](https://spdx.dev/)
- [CycloneDX](https://cyclonedx.org/)
- [OWASP Top 10 CI/CD Security Risks](https://owasp.org/www-project-top-10-ci-cd-security-risks/)
