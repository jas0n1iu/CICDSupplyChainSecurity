#!/bin/bash
# Docker 镜像签名脚本
# 使用 Cosign 签名和验证 Docker 镜像

set -e

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 显示帮助信息
show_help() {
    echo "Docker 镜像签名工具"
    echo ""
    echo "用法: $0 [选项] <image-name[:tag]>"
    echo ""
    echo "选项:"
    echo "  -k, --key FILE        使用指定的私钥文件签名"
    echo "  -p, --password PASS   私钥密码"
    echo "  -g, --generate        生成新的密钥对"
    echo "  -v, --verify          验证镜像签名"
    echo "  -s, --sbom FILE       附加 SBOM 文件到镜像"
    echo "  -h, --help            显示此帮助信息"
    echo ""
    echo "示例:"
    echo "  # 生成密钥对"
    echo "  $0 --generate"
    echo ""
    echo "  # 使用密钥签名镜像"
    echo "  $0 --key cosign.key demo-app:latest"
    echo ""
    echo "  # 验证镜像签名"
    echo "  $0 --verify demo-app:latest"
    echo ""
    echo "  # 附加 SBOM"
    echo "  $0 --sbom sbom.spdx.json demo-app:latest"
}

# 检查 Cosign 是否安装
check_cosign() {
    if ! command -v cosign &> /dev/null; then
        echo -e "${YELLOW}⚠️  Cosign 未安装，正在安装...${NC}"
        COSIGN_VERSION="2.2.2"
        curl -sSfL "https://github.com/sigstore/cosign/releases/download/v${COSIGN_VERSION}/cosign-linux-amd64" \
            -o /usr/local/bin/cosign
        chmod +x /usr/local/bin/cosign
        echo -e "${GREEN}✅ Cosign 安装完成${NC}"
    fi
}

# 生成密钥对
generate_keys() {
    echo -e "${GREEN}🔑 生成 Cosign 密钥对${NC}"
    echo ""
    
    if [ -f "cosign.key" ] || [ -f "cosign.pub" ]; then
        echo -e "${YELLOW}⚠️  密钥文件已存在${NC}"
        read -p "是否覆盖? (y/N) " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            echo "取消操作"
            exit 0
        fi
    fi
    
    cosign generate-key-pair
    
    echo ""
    echo -e "${GREEN}✅ 密钥对生成完成${NC}"
    echo "  私钥: cosign.key"
    echo "  公钥: cosign.pub"
    echo ""
    echo -e "${YELLOW}⚠️  请妥善保管私钥文件！${NC}"
    echo "建议:"
    echo "  1. 将私钥存储在安全的密钥管理系统中"
    echo "  2. 不要将私钥提交到版本控制系统"
    echo "  3. 使用强密码保护私钥"
}

# 签名镜像
sign_image() {
    local image=$1
    local key_file=$2
    local password=$3
    
    echo -e "${GREEN}🔐 签名 Docker 镜像${NC}"
    echo "镜像: $image"
    echo ""
    
    if [ -n "$key_file" ]; then
        # 使用密钥文件签名
        echo "使用密钥文件: $key_file"
        
        if [ -n "$password" ]; then
            export COSIGN_PASSWORD="$password"
        fi
        
        cosign sign --key "$key_file" "$image"
    else
        # 使用无密钥签名（需要 OIDC）
        echo "使用无密钥签名（Keyless signing）"
        echo "注意: 需要 OIDC 提供商（如 GitHub Actions）"
        cosign sign "$image"
    fi
    
    echo ""
    echo -e "${GREEN}✅ 镜像签名完成${NC}"
}

# 验证签名
verify_signature() {
    local image=$1
    local key_file=${2:-cosign.pub}
    
    echo -e "${GREEN}✅ 验证镜像签名${NC}"
    echo "镜像: $image"
    echo ""
    
    if [ -f "$key_file" ]; then
        echo "使用公钥: $key_file"
        cosign verify --key "$key_file" "$image"
    else
        echo "使用无密钥验证"
        cosign verify "$image"
    fi
    
    echo ""
    echo -e "${GREEN}✅ 签名验证成功${NC}"
}

# 附加 SBOM
attach_sbom() {
    local image=$1
    local sbom_file=$2
    
    echo -e "${GREEN}📎 附加 SBOM 到镜像${NC}"
    echo "镜像: $image"
    echo "SBOM: $sbom_file"
    echo ""
    
    if [ ! -f "$sbom_file" ]; then
        echo -e "${RED}错误: SBOM 文件不存在: $sbom_file${NC}"
        exit 1
    fi
    
    cosign attach sbom --sbom "$sbom_file" "$image"
    
    echo ""
    echo -e "${GREEN}✅ SBOM 附加完成${NC}"
    
    # 验证 SBOM
    echo ""
    echo "验证附加的 SBOM:"
    cosign verify-attestation --type spdxjson --key cosign.pub "$image" 2>/dev/null || \
        echo "注意: SBOM 已附加，但需要签名才能验证"
}

# 主函数
main() {
    check_cosign
    
    # 解析参数
    ACTION=""
    IMAGE=""
    KEY_FILE=""
    PASSWORD=""
    SBOM_FILE=""
    
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_help
                exit 0
                ;;
            -g|--generate)
                ACTION="generate"
                shift
                ;;
            -v|--verify)
                ACTION="verify"
                shift
                ;;
            -k|--key)
                KEY_FILE="$2"
                shift 2
                ;;
            -p|--password)
                PASSWORD="$2"
                shift 2
                ;;
            -s|--sbom)
                SBOM_FILE="$2"
                shift 2
                ;;
            *)
                IMAGE="$1"
                shift
                ;;
        esac
    done
    
    # 执行操作
    case $ACTION in
        generate)
            generate_keys
            ;;
        verify)
            if [ -z "$IMAGE" ]; then
                echo -e "${RED}错误: 请提供镜像名称${NC}"
                show_help
                exit 1
            fi
            verify_signature "$IMAGE" "$KEY_FILE"
            ;;
        *)
            if [ -z "$IMAGE" ]; then
                echo -e "${RED}错误: 请提供镜像名称${NC}"
                show_help
                exit 1
            fi
            
            if [ -n "$SBOM_FILE" ]; then
                attach_sbom "$IMAGE" "$SBOM_FILE"
            else
                sign_image "$IMAGE" "$KEY_FILE" "$PASSWORD"
            fi
            ;;
    esac
}

main "$@"
