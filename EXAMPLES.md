# 使用示例

本文档提供完整的使用示例和演示场景。

## 目录

1. [快速开始](#快速开始)
2. [完整工作流演示](#完整工作流演示)
3. [GitHub Actions 示例](#github-actions-示例)
4. [Jenkins 示例](#jenkins-示例)
5. [本地开发示例](#本地开发示例)
6. [高级场景](#高级场景)

---

## 快速开始

### 5 分钟快速演示

```bash
# 1. 克隆仓库
git clone <your-repo-url>
cd ci-cd-supply-chain-security

# 2. 构建应用
cd app
npm install
npm test

# 3. 构建 Docker 镜像
cd ..
docker build -t demo-app:latest ./app

# 4. 运行应用
docker run -p 3000:3000 demo-app:latest

# 5. 访问应用
# 打开浏览器访问 http://localhost:3000
```

---

## 完整工作流演示

### 场景：从代码到生产的完整流程

```bash
# 步骤 1: 开发和测试
cd app
npm install
npm test
echo "✅ 测试通过"

# 步骤 2: 构建镜像
cd ..
docker build -t demo-app:v1.0.0 ./app
echo "✅ 镜像构建完成"

# 步骤 3: 生成 SBOM
./scripts/generate-sbom.sh demo-app:v1.0.0 ./sbom-output
echo "✅ SBOM 生成完成"

# 步骤 4: 扫描漏洞
grype demo-app:v1.0.0 -o table
grype demo-app:v1.0.0 -o json --file vulnerability-report.json
echo "✅ 漏洞扫描完成"

# 步骤 5: 签名镜像
./scripts/sign-image.sh --generate  # 首次运行生成密钥
./scripts/sign-image.sh --key cosign.key demo-app:v1.0.0
echo "✅ 镜像签名完成"

# 步骤 6: 验证签名
./scripts/sign-image.sh --verify demo-app:v1.0.0
echo "✅ 签名验证成功"

# 步骤 7: 附加 SBOM 到镜像
./scripts/sign-image.sh --sbom ./sbom-output/sbom.spdx.json demo-app:v1.0.0
echo "✅ SBOM 附加完成"

# 步骤 8: 推送到仓库（需要先登录）
docker login
docker tag demo-app:v1.0.0 your-username/demo-app:v1.0.0
docker push your-username/demo-app:v1.0.0
echo "✅ 镜像推送完成"

# 步骤 9: 部署
docker run -d -p 3000:3000 --name demo-app your-username/demo-app:v1.0.0
echo "✅ 应用部署完成"

# 步骤 10: 健康检查
sleep 5
curl http://localhost:3000/health
echo "✅ 应用运行正常"
```

---

## GitHub Actions 示例

### 示例 1: 自动触发构建

```bash
# 推送代码触发工作流
git add .
git commit -m "feat: add new feature"
git push origin main

# 工作流会自动执行：
# 1. 运行测试
# 2. 构建镜像
# 3. 生成 SBOM
# 4. 扫描漏洞
# 5. 签名镜像
# 6. 推送到 Docker Hub
# 7. 部署（如果是 main 分支）
```

### 示例 2: Pull Request 检查

```bash
# 创建功能分支
git checkout -b feature/new-api

# 修改代码
# ... 编辑文件 ...

# 提交并推送
git add .
git commit -m "feat: add new API endpoint"
git push origin feature/new-api

# 创建 Pull Request
# 工作流会自动运行测试和安全检查
# 但不会推送镜像或部署
```

### 示例 3: 手动触发工作流

1. 进入 GitHub 仓库的 Actions 标签
2. 选择 "CI/CD 供应链安全流水线"
3. 点击 "Run workflow"
4. 选择分支
5. 点击 "Run workflow" 按钮

### 示例 4: 查看制品

```bash
# 下载 SBOM 制品
gh run download <run-id> -n sbom-reports

# 查看 SBOM
cat sbom.spdx.json | jq '.packages[] | {name, version, license: .licenseConcluded}'

# 下载漏洞报告
gh run download <run-id> -n vulnerability-report

# 查看漏洞统计
cat vulnerability-report.json | jq '[.matches[] | .vulnerability.severity] | group_by(.) | map({severity: .[0], count: length})'
```

---

## Jenkins 示例

### 示例 1: 手动触发构建

1. 登录 Jenkins
2. 找到 "ci-cd-supply-chain" 项目
3. 点击 "Build Now"
4. 查看控制台输出

### 示例 2: 自动触发构建

配置 Webhook 自动触发：

```groovy
// 在 Jenkinsfile 中添加触发器
triggers {
    pollSCM('H/5 * * * *')  // 每 5 分钟检查一次
    // 或使用 GitHub webhook
}
```

### 示例 3: 参数化构建

```groovy
// 添加构建参数
parameters {
    choice(
        name: 'ENVIRONMENT',
        choices: ['dev', 'staging', 'production'],
        description: '部署环境'
    )
    booleanParam(
        name: 'SKIP_TESTS',
        defaultValue: false,
        description: '跳过测试'
    )
}
```

### 示例 4: 查看制品

1. 进入构建详情页
2. 点击 "Build Artifacts"
3. 下载 SBOM 和漏洞报告

---

## 本地开发示例

### 示例 1: 开发新功能

```bash
# 1. 创建功能分支
git checkout -b feature/user-auth

# 2. 修改代码
cd app
# 编辑 server.js 添加新端点

# 3. 本地测试
npm test

# 4. 本地运行
npm start
# 访问 http://localhost:3000 测试

# 5. 构建镜像测试
cd ..
docker build -t demo-app:dev ./app
docker run -p 3000:3000 demo-app:dev

# 6. 提交代码
git add .
git commit -m "feat: add user authentication"
git push origin feature/user-auth
```

### 示例 2: 调试构建问题

```bash
# 1. 构建镜像（显示详细输出）
docker build --progress=plain -t demo-app:debug ./app

# 2. 检查镜像层
docker history demo-app:debug

# 3. 进入容器调试
docker run -it --entrypoint /bin/sh demo-app:debug

# 4. 检查依赖
npm list

# 5. 检查文件
ls -la
```

### 示例 3: 测试 SBOM 生成

```bash
# 1. 构建镜像
docker build -t demo-app:test ./app

# 2. 生成 SBOM
./scripts/generate-sbom.sh demo-app:test ./test-sbom

# 3. 查看 SBOM 内容
cat ./test-sbom/sbom.txt | head -n 50

# 4. 验证 SBOM
./scripts/verify-sbom.sh ./test-sbom/sbom.spdx.json

# 5. 使用 SBOM 扫描漏洞
grype sbom:./test-sbom/sbom.spdx.json
```

### 示例 4: 测试镜像签名

```bash
# 1. 生成测试密钥对
./scripts/sign-image.sh --generate

# 2. 签名镜像
./scripts/sign-image.sh --key cosign.key demo-app:test

# 3. 验证签名
./scripts/sign-image.sh --verify demo-app:test

# 4. 查看签名信息
cosign tree demo-app:test
```

---

## 高级场景

### 场景 1: 多环境部署

```bash
# 构建不同环境的镜像
docker build -t demo-app:dev --build-arg ENV=development ./app
docker build -t demo-app:staging --build-arg ENV=staging ./app
docker build -t demo-app:prod --build-arg ENV=production ./app

# 为每个环境生成 SBOM
./scripts/generate-sbom.sh demo-app:dev ./sbom-dev
./scripts/generate-sbom.sh demo-app:staging ./sbom-staging
./scripts/generate-sbom.sh demo-app:prod ./sbom-prod

# 签名生产镜像
./scripts/sign-image.sh --key cosign.key demo-app:prod
```

### 场景 2: 漏洞修复工作流

```bash
# 1. 扫描发现漏洞
grype demo-app:latest -o json --file vuln-before.json

# 2. 查看严重漏洞
cat vuln-before.json | jq '.matches[] | select(.vulnerability.severity=="Critical")'

# 3. 更新依赖
cd app
npm update
npm audit fix

# 4. 重新构建
cd ..
docker build -t demo-app:patched ./app

# 5. 再次扫描
grype demo-app:patched -o json --file vuln-after.json

# 6. 比较结果
echo "修复前:"
cat vuln-before.json | jq '[.matches[] | .vulnerability.severity] | group_by(.) | map({severity: .[0], count: length})'
echo "修复后:"
cat vuln-after.json | jq '[.matches[] | .vulnerability.severity] | group_by(.) | map({severity: .[0], count: length})'
```

### 场景 3: SBOM 差异分析

```bash
# 1. 生成两个版本的 SBOM
./scripts/generate-sbom.sh demo-app:v1.0.0 ./sbom-v1
./scripts/generate-sbom.sh demo-app:v1.1.0 ./sbom-v2

# 2. 提取包列表
jq -r '.packages[] | "\(.name)@\(.versionInfo)"' ./sbom-v1/sbom.spdx.json | sort > packages-v1.txt
jq -r '.packages[] | "\(.name)@\(.versionInfo)"' ./sbom-v2/sbom.spdx.json | sort > packages-v2.txt

# 3. 比较差异
echo "新增的包:"
comm -13 packages-v1.txt packages-v2.txt

echo "删除的包:"
comm -23 packages-v1.txt packages-v2.txt

echo "共同的包:"
comm -12 packages-v1.txt packages-v2.txt | wc -l
```

### 场景 4: 合规性报告生成

```bash
# 1. 生成完整的 SBOM
./scripts/generate-sbom.sh demo-app:latest ./compliance

# 2. 生成漏洞报告
grype demo-app:latest -o json --file ./compliance/vulnerabilities.json

# 3. 生成许可证报告
./scripts/verify-sbom.sh --licenses ./compliance/sbom.spdx.json > ./compliance/licenses.txt

# 4. 生成签名证明
cosign verify --key cosign.pub demo-app:latest > ./compliance/signature-proof.txt

# 5. 打包所有报告
tar -czf compliance-report-$(date +%Y%m%d).tar.gz ./compliance/

echo "✅ 合规性报告已生成"
```

### 场景 5: 持续监控

```bash
#!/bin/bash
# continuous-monitoring.sh

# 定期扫描已部署的镜像
while true; do
    echo "$(date): 开始扫描..."
    
    # 扫描漏洞
    grype demo-app:latest -o json --file scan-$(date +%Y%m%d-%H%M%S).json
    
    # 检查严重漏洞
    CRITICAL=$(jq '[.matches[] | select(.vulnerability.severity=="Critical")] | length' scan-*.json | tail -n 1)
    
    if [ "$CRITICAL" -gt 0 ]; then
        echo "⚠️  发现 $CRITICAL 个严重漏洞！"
        # 发送告警（例如发送邮件或 Slack 通知）
    fi
    
    # 每天扫描一次
    sleep 86400
done
```

---

## 故障排除示例

### 示例 1: 调试构建失败

```bash
# 查看详细构建日志
docker build --progress=plain --no-cache -t demo-app:debug ./app 2>&1 | tee build.log

# 检查特定层
docker build --target builder -t demo-app:builder ./app
docker run -it demo-app:builder /bin/sh
```

### 示例 2: 调试签名问题

```bash
# 检查 Cosign 配置
cosign version

# 验证密钥
cosign public-key --key cosign.key

# 查看镜像签名
cosign tree demo-app:latest

# 详细验证日志
cosign verify --key cosign.pub demo-app:latest -v
```

---

## 下一步

- 查看 [SETUP.md](SETUP.md) 了解详细配置
- 查看 [SECURITY.md](SECURITY.md) 了解安全最佳实践
- 探索 GitHub Actions 和 Jenkins 配置文件
- 自定义工作流以满足您的需求
