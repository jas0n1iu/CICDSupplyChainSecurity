# 设置指南

本文档提供详细的设置和配置说明。

## 目录

1. [前置要求](#前置要求)
2. [工具安装](#工具安装)
3. [GitHub Actions 配置](#github-actions-配置)
4. [Jenkins 配置](#jenkins-配置)
5. [本地开发](#本地开发)
6. [故障排除](#故障排除)

---

## 前置要求

### 必需工具

- **Docker** (>= 20.10)
  - 用于构建和运行容器
  - [安装指南](https://docs.docker.com/get-docker/)

- **Git** (>= 2.30)
  - 版本控制
  - [安装指南](https://git-scm.com/downloads)

- **Node.js** (>= 18.0)
  - 运行示例应用
  - [安装指南](https://nodejs.org/)

### 可选工具（供应链安全）

- **Syft** - SBOM 生成
  ```bash
  curl -sSfL https://raw.githubusercontent.com/anchore/syft/main/install.sh | sh -s -- -b /usr/local/bin
  ```

- **Grype** - 漏洞扫描
  ```bash
  curl -sSfL https://raw.githubusercontent.com/anchore/grype/main/install.sh | sh -s -- -b /usr/local/bin
  ```

- **Cosign** - 镜像签名
  ```bash
  # Linux
  curl -sSfL https://github.com/sigstore/cosign/releases/download/v2.2.2/cosign-linux-amd64 -o /usr/local/bin/cosign
  chmod +x /usr/local/bin/cosign
  
  # macOS
  brew install cosign
  ```

- **jq** - JSON 处理
  ```bash
  # Ubuntu/Debian
  sudo apt-get install jq
  
  # macOS
  brew install jq
  ```

---

## 工具安装

### 一键安装脚本

创建并运行以下脚本安装所有工具：

```bash
#!/bin/bash
# install-tools.sh

echo "安装供应链安全工具..."

# Syft
echo "安装 Syft..."
curl -sSfL https://raw.githubusercontent.com/anchore/syft/main/install.sh | sh -s -- -b /usr/local/bin

# Grype
echo "安装 Grype..."
curl -sSfL https://raw.githubusercontent.com/anchore/grype/main/install.sh | sh -s -- -b /usr/local/bin

# Cosign
echo "安装 Cosign..."
COSIGN_VERSION="2.2.2"
curl -sSfL "https://github.com/sigstore/cosign/releases/download/v${COSIGN_VERSION}/cosign-linux-amd64" -o /usr/local/bin/cosign
chmod +x /usr/local/bin/cosign

# jq
echo "安装 jq..."
sudo apt-get update && sudo apt-get install -y jq

echo "✅ 所有工具安装完成"
echo ""
echo "验证安装:"
syft version
grype version
cosign version
jq --version
```

运行：
```bash
chmod +x install-tools.sh
./install-tools.sh
```

---

## GitHub Actions 配置

### 1. Fork 仓库

Fork 此仓库到您的 GitHub 账号。

### 2. 配置 Secrets

在仓库设置中添加以下 Secrets（Settings → Secrets and variables → Actions）：

#### 必需 Secrets

| Secret 名称 | 说明 | 获取方式 |
|------------|------|---------|
| `DOCKER_USERNAME` | Docker Hub 用户名 | 您的 Docker Hub 账号 |
| `DOCKER_PASSWORD` | Docker Hub 密码/令牌 | Docker Hub → Account Settings → Security |

#### 可选 Secrets（用于密钥签名）

| Secret 名称 | 说明 | 获取方式 |
|------------|------|---------|
| `COSIGN_PRIVATE_KEY` | Cosign 私钥 | 运行 `cosign generate-key-pair` |
| `COSIGN_PASSWORD` | 私钥密码 | 生成密钥时设置的密码 |

### 3. 生成 Cosign 密钥对（可选）

如果要使用密钥签名（而非无密钥签名）：

```bash
# 生成密钥对
cosign generate-key-pair

# 这会生成两个文件：
# - cosign.key (私钥 - 添加到 GitHub Secrets)
# - cosign.pub (公钥 - 可以公开)
```

将 `cosign.key` 的内容添加到 `COSIGN_PRIVATE_KEY` Secret。

### 4. 启用工作流

1. 进入仓库的 Actions 标签
2. 如果工作流被禁用，点击 "I understand my workflows, go ahead and enable them"
3. 推送代码到 `main` 分支或创建 Pull Request 触发工作流

### 5. 查看工作流执行

- 进入 Actions 标签查看工作流运行状态
- 点击具体的工作流查看详细日志
- 下载制品（SBOM、漏洞报告等）

---

## Jenkins 配置

### 1. 安装 Jenkins

```bash
# 使用 Docker 运行 Jenkins
docker run -d \
  --name jenkins \
  -p 8080:8080 \
  -p 50000:50000 \
  -v jenkins_home:/var/jenkins_home \
  jenkins/jenkins:lts
```

访问 http://localhost:8080 完成初始设置。

### 2. 安装必需插件

在 Jenkins 中安装以下插件：

- Docker Pipeline
- Git
- Pipeline
- Credentials Binding

### 3. 配置凭据

在 Jenkins 中添加凭据（Manage Jenkins → Credentials）：

#### Docker Hub 凭据

1. 点击 "Add Credentials"
2. 类型：Username with password
3. ID: `docker-hub-credentials`
4. Username: 您的 Docker Hub 用户名
5. Password: 您的 Docker Hub 密码/令牌

#### Cosign 密钥（可选）

1. 点击 "Add Credentials"
2. 类型：Secret file
3. ID: `cosign-key`
4. File: 上传 `cosign.key` 文件

### 4. 创建 Pipeline 项目

1. 点击 "New Item"
2. 输入项目名称（如 "ci-cd-supply-chain"）
3. 选择 "Pipeline"
4. 点击 "OK"

### 5. 配置 Pipeline

在 Pipeline 配置中：

1. **Definition**: Pipeline script from SCM
2. **SCM**: Git
3. **Repository URL**: 您的仓库 URL
4. **Script Path**: `jenkins/Jenkinsfile`
5. 保存配置

### 6. 运行构建

点击 "Build Now" 开始构建。

---

## 本地开发

### 1. 克隆仓库

```bash
git clone <your-repo-url>
cd ci-cd-supply-chain-security
```

### 2. 构建应用

```bash
cd app
npm install
npm test
```

### 3. 构建 Docker 镜像

```bash
docker build -t demo-app:latest ./app
```

### 4. 运行应用

**使用 Docker**:
```bash
docker run -p 3000:3000 demo-app:latest
```

**使用 Docker Compose**:
```bash
docker-compose up -d
```

访问 http://localhost:3000

### 5. 生成 SBOM

```bash
chmod +x scripts/generate-sbom.sh
./scripts/generate-sbom.sh demo-app:latest
```

### 6. 扫描漏洞

```bash
grype demo-app:latest
```

### 7. 签名镜像

```bash
chmod +x scripts/sign-image.sh

# 生成密钥对
./scripts/sign-image.sh --generate

# 签名镜像
./scripts/sign-image.sh --key cosign.key demo-app:latest

# 验证签名
./scripts/sign-image.sh --verify demo-app:latest
```

---

## 故障排除

### 问题 1: Docker 构建失败

**症状**: `docker build` 命令失败

**解决方案**:
```bash
# 清理 Docker 缓存
docker system prune -a

# 重新构建
docker build --no-cache -t demo-app:latest ./app
```

### 问题 2: Syft 找不到镜像

**症状**: `Error: could not fetch image`

**解决方案**:
```bash
# 确保镜像存在
docker images | grep demo-app

# 使用完整镜像名称
syft packages docker:demo-app:latest
```

### 问题 3: Cosign 签名失败

**症状**: `Error: signing [demo-app:latest]: getting signer`

**解决方案**:
```bash
# 检查密钥文件
ls -la cosign.key cosign.pub

# 设置密码环境变量
export COSIGN_PASSWORD="your-password"

# 重新签名
cosign sign --key cosign.key demo-app:latest
```

### 问题 4: GitHub Actions 工作流失败

**症状**: 工作流在推送镜像步骤失败

**解决方案**:
1. 检查 Docker Hub 凭据是否正确配置
2. 确认 Docker Hub 令牌有推送权限
3. 检查镜像名称格式：`username/image:tag`

### 问题 5: Jenkins 构建失败

**症状**: Jenkins 无法访问 Docker

**解决方案**:
```bash
# 将 Jenkins 用户添加到 docker 组
sudo usermod -aG docker jenkins

# 重启 Jenkins
sudo systemctl restart jenkins
```

### 问题 6: 权限错误

**症状**: `Permission denied` 执行脚本时

**解决方案**:
```bash
# 添加执行权限
chmod +x scripts/*.sh

# 或者使用 bash 执行
bash scripts/generate-sbom.sh demo-app:latest
```

---

## 下一步

- 阅读 [README.md](README.md) 了解项目概述
- 查看 [SECURITY.md](SECURITY.md) 了解安全最佳实践
- 探索 `.github/workflows/ci-cd.yml` 了解 GitHub Actions 配置
- 探索 `jenkins/Jenkinsfile` 了解 Jenkins 配置

---

## 获取帮助

如果遇到问题：

1. 查看本文档的故障排除部分
2. 检查工具的官方文档：
   - [Syft](https://github.com/anchore/syft)
   - [Grype](https://github.com/anchore/grype)
   - [Cosign](https://github.com/sigstore/cosign)
3. 查看 GitHub Actions 或 Jenkins 的构建日志
4. 在项目仓库提交 Issue
