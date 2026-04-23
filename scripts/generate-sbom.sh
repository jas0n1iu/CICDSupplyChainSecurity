#!/bin/bash
# SBOM 生成脚本
# 使用 Syft 为 Docker 镜像生成软件物料清单

set -e

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 检查参数
if [ $# -eq 0 ]; then
    echo -e "${RED}错误: 请提供 Docker 镜像名称${NC}"
    echo "用法: $0 <image-name[:tag]> [output-dir]"
    echo "示例: $0 demo-app:latest ./sbom-output"
    exit 1
fi

IMAGE_NAME=$1
OUTPUT_DIR=${2:-.}

echo -e "${GREEN}📋 SBOM 生成工具${NC}"
echo "镜像: $IMAGE_NAME"
echo "输出目录: $OUTPUT_DIR"
echo ""

# 检查 Syft 是否安装
if ! command -v syft &> /dev/null; then
    echo -e "${YELLOW}⚠️  Syft 未安装，正在安装...${NC}"
    curl -sSfL https://raw.githubusercontent.com/anchore/syft/main/install.sh | sh -s -- -b /usr/local/bin
    echo -e "${GREEN}✅ Syft 安装完成${NC}"
fi

# 创建输出目录
mkdir -p "$OUTPUT_DIR"

# 生成 SBOM（多种格式）
echo -e "${GREEN}生成 SBOM...${NC}"

# 1. SPDX JSON 格式（推荐用于自动化处理）
echo "  - SPDX JSON 格式"
syft packages "docker:${IMAGE_NAME}" \
    -o spdx-json="${OUTPUT_DIR}/sbom.spdx.json" \
    --quiet

# 2. CycloneDX JSON 格式（另一种流行标准）
echo "  - CycloneDX JSON 格式"
syft packages "docker:${IMAGE_NAME}" \
    -o cyclonedx-json="${OUTPUT_DIR}/sbom.cyclonedx.json" \
    --quiet

# 3. 表格格式（人类可读）
echo "  - 表格格式（人类可读）"
syft packages "docker:${IMAGE_NAME}" \
    -o table > "${OUTPUT_DIR}/sbom.txt"

# 4. Syft JSON 格式（包含最详细信息）
echo "  - Syft JSON 格式"
syft packages "docker:${IMAGE_NAME}" \
    -o syft-json="${OUTPUT_DIR}/sbom.syft.json" \
    --quiet

echo ""
echo -e "${GREEN}✅ SBOM 生成完成${NC}"
echo ""

# 显示统计信息
echo "📊 SBOM 统计信息:"
echo "----------------------------------------"

# 统计包数量
PACKAGE_COUNT=$(jq '.packages | length' "${OUTPUT_DIR}/sbom.spdx.json")
echo "  总包数: $PACKAGE_COUNT"

# 统计不同类型的包
echo ""
echo "  按类型分类:"
jq -r '.packages | group_by(.packageType) | .[] | "\(.length) \(.[0].packageType)"' \
    "${OUTPUT_DIR}/sbom.syft.json" 2>/dev/null || echo "  (详细分类需要 Syft JSON 格式)"

# 统计许可证
echo ""
echo "  许可证分布:"
jq -r '.packages[].licenseConcluded // "NOASSERTION"' "${OUTPUT_DIR}/sbom.spdx.json" | \
    sort | uniq -c | sort -rn | head -n 10

echo ""
echo "----------------------------------------"
echo ""

# 显示生成的文件
echo "📁 生成的文件:"
ls -lh "${OUTPUT_DIR}"/sbom.* | awk '{print "  " $9 " (" $5 ")"}'

echo ""
echo -e "${GREEN}🎉 完成！${NC}"
echo ""
echo "下一步:"
echo "  1. 查看 SBOM: cat ${OUTPUT_DIR}/sbom.txt"
echo "  2. 验证 SBOM: ./scripts/verify-sbom.sh ${OUTPUT_DIR}/sbom.spdx.json"
echo "  3. 扫描漏洞: grype sbom:${OUTPUT_DIR}/sbom.spdx.json"
