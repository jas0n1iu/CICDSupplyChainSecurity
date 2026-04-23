#!/bin/bash
# SBOM 验证和分析脚本
# 验证 SBOM 完整性并生成分析报告

set -e

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 显示帮助信息
show_help() {
    echo "SBOM 验证和分析工具"
    echo ""
    echo "用法: $0 [选项] <sbom-file>"
    echo ""
    echo "选项:"
    echo "  -f, --format FORMAT   SBOM 格式 (spdx, cyclonedx, syft)"
    echo "  -r, --report          生成详细分析报告"
    echo "  -v, --vulnerabilities 扫描漏洞"
    echo "  -l, --licenses        分析许可证"
    echo "  -h, --help            显示此帮助信息"
    echo ""
    echo "示例:"
    echo "  $0 sbom.spdx.json"
    echo "  $0 --report --vulnerabilities sbom.spdx.json"
}

# 检查依赖
check_dependencies() {
    local missing=0
    
    if ! command -v jq &> /dev/null; then
        echo -e "${RED}错误: 需要安装 jq${NC}"
        echo "安装: sudo apt-get install jq 或 brew install jq"
        missing=1
    fi
    
    if [ $missing -eq 1 ]; then
        exit 1
    fi
}

# 检测 SBOM 格式
detect_format() {
    local file=$1
    
    if jq -e '.spdxVersion' "$file" &> /dev/null; then
        echo "spdx"
    elif jq -e '.bomFormat' "$file" &> /dev/null; then
        echo "cyclonedx"
    elif jq -e '.schema.version' "$file" &> /dev/null; then
        echo "syft"
    else
        echo "unknown"
    fi
}

# 验证 SBOM 基本结构
validate_sbom() {
    local file=$1
    local format=$2
    
    echo -e "${GREEN}🔍 验证 SBOM 结构${NC}"
    echo "文件: $file"
    echo "格式: $format"
    echo ""
    
    local valid=1
    
    case $format in
        spdx)
            # 验证 SPDX 必需字段
            if ! jq -e '.spdxVersion' "$file" &> /dev/null; then
                echo -e "${RED}❌ 缺少 spdxVersion 字段${NC}"
                valid=0
            fi
            
            if ! jq -e '.packages' "$file" &> /dev/null; then
                echo -e "${RED}❌ 缺少 packages 字段${NC}"
                valid=0
            fi
            
            if [ $valid -eq 1 ]; then
                echo -e "${GREEN}✅ SPDX SBOM 结构有效${NC}"
            fi
            ;;
            
        cyclonedx)
            # 验证 CycloneDX 必需字段
            if ! jq -e '.bomFormat' "$file" &> /dev/null; then
                echo -e "${RED}❌ 缺少 bomFormat 字段${NC}"
                valid=0
            fi
            
            if ! jq -e '.components' "$file" &> /dev/null; then
                echo -e "${RED}❌ 缺少 components 字段${NC}"
                valid=0
            fi
            
            if [ $valid -eq 1 ]; then
                echo -e "${GREEN}✅ CycloneDX SBOM 结构有效${NC}"
            fi
            ;;
            
        syft)
            if ! jq -e '.artifacts' "$file" &> /dev/null; then
                echo -e "${RED}❌ 缺少 artifacts 字段${NC}"
                valid=0
            fi
            
            if [ $valid -eq 1 ]; then
                echo -e "${GREEN}✅ Syft SBOM 结构有效${NC}"
            fi
            ;;
            
        *)
            echo -e "${RED}❌ 未知的 SBOM 格式${NC}"
            valid=0
            ;;
    esac
    
    echo ""
    return $((1 - valid))
}

# 生成统计报告
generate_statistics() {
    local file=$1
    local format=$2
    
    echo -e "${BLUE}📊 SBOM 统计信息${NC}"
    echo "========================================"
    echo ""
    
    case $format in
        spdx)
            # 包数量
            local pkg_count=$(jq '.packages | length' "$file")
            echo "📦 总包数: $pkg_count"
            
            # 许可证统计
            echo ""
            echo "📜 许可证分布 (前 10):"
            jq -r '.packages[].licenseConcluded // "NOASSERTION"' "$file" | \
                sort | uniq -c | sort -rn | head -n 10 | \
                awk '{printf "  %3d  %s\n", $1, $2}'
            
            # 包类型统计（如果有）
            if jq -e '.packages[0].packageType' "$file" &> /dev/null; then
                echo ""
                echo "📂 包类型分布:"
                jq -r '.packages[].packageType // "unknown"' "$file" | \
                    sort | uniq -c | sort -rn | \
                    awk '{printf "  %3d  %s\n", $1, $2}'
            fi
            ;;
            
        cyclonedx)
            # 组件数量
            local comp_count=$(jq '.components | length' "$file")
            echo "📦 总组件数: $comp_count"
            
            # 许可证统计
            echo ""
            echo "📜 许可证分布 (前 10):"
            jq -r '.components[].licenses[]?.license.id // "NOASSERTION"' "$file" | \
                sort | uniq -c | sort -rn | head -n 10 | \
                awk '{printf "  %3d  %s\n", $1, $2}'
            
            # 组件类型统计
            echo ""
            echo "📂 组件类型分布:"
            jq -r '.components[].type // "unknown"' "$file" | \
                sort | uniq -c | sort -rn | \
                awk '{printf "  %3d  %s\n", $1, $2}'
            ;;
            
        syft)
            # 制品数量
            local art_count=$(jq '.artifacts | length' "$file")
            echo "📦 总制品数: $art_count"
            
            # 类型统计
            echo ""
            echo "📂 制品类型分布:"
            jq -r '.artifacts[].type // "unknown"' "$file" | \
                sort | uniq -c | sort -rn | \
                awk '{printf "  %3d  %s\n", $1, $2}'
            ;;
    esac
    
    echo ""
    echo "========================================"
    echo ""
}

# 许可证分析
analyze_licenses() {
    local file=$1
    local format=$2
    
    echo -e "${BLUE}📜 许可证详细分析${NC}"
    echo "========================================"
    echo ""
    
    case $format in
        spdx)
            echo "所有许可证:"
            jq -r '.packages[] | "\(.name) (\(.versionInfo // "unknown")): \(.licenseConcluded // "NOASSERTION")"' "$file" | \
                sort | head -n 50
            
            # 检查潜在的许可证问题
            echo ""
            echo "⚠️  需要注意的许可证:"
            jq -r '.packages[] | select(.licenseConcluded | contains("GPL") or contains("AGPL")) | "\(.name): \(.licenseConcluded)"' "$file" || \
                echo "  未发现 GPL/AGPL 许可证"
            ;;
            
        cyclonedx)
            echo "所有许可证:"
            jq -r '.components[] | "\(.name) (\(.version // "unknown")): \(.licenses[]?.license.id // "NOASSERTION")"' "$file" | \
                sort | head -n 50
            ;;
    esac
    
    echo ""
    echo "========================================"
    echo ""
}

# 漏洞扫描
scan_vulnerabilities() {
    local file=$1
    
    echo -e "${BLUE}🔍 扫描漏洞${NC}"
    echo "========================================"
    echo ""
    
    if ! command -v grype &> /dev/null; then
        echo -e "${YELLOW}⚠️  Grype 未安装，正在安装...${NC}"
        curl -sSfL https://raw.githubusercontent.com/anchore/grype/main/install.sh | sh -s -- -b /usr/local/bin
    fi
    
    echo "使用 Grype 扫描 SBOM..."
    grype "sbom:$file" -o table
    
    echo ""
    echo "生成 JSON 报告..."
    grype "sbom:$file" -o json --file vulnerability-scan-report.json
    
    # 统计漏洞
    local critical=$(jq '[.matches[] | select(.vulnerability.severity=="Critical")] | length' vulnerability-scan-report.json)
    local high=$(jq '[.matches[] | select(.vulnerability.severity=="High")] | length' vulnerability-scan-report.json)
    local medium=$(jq '[.matches[] | select(.vulnerability.severity=="Medium")] | length' vulnerability-scan-report.json)
    local low=$(jq '[.matches[] | select(.vulnerability.severity=="Low")] | length' vulnerability-scan-report.json)
    
    echo ""
    echo "漏洞统计:"
    echo "  🔴 严重: $critical"
    echo "  🟠 高危: $high"
    echo "  🟡 中危: $medium"
    echo "  🟢 低危: $low"
    
    if [ $critical -gt 0 ] || [ $high -gt 0 ]; then
        echo ""
        echo -e "${RED}⚠️  发现高危或严重漏洞，建议立即修复！${NC}"
    fi
    
    echo ""
    echo "详细报告已保存到: vulnerability-scan-report.json"
    echo ""
    echo "========================================"
    echo ""
}

# 生成完整报告
generate_report() {
    local file=$1
    local format=$2
    local report_file="sbom-analysis-report.txt"
    
    echo -e "${GREEN}📄 生成分析报告${NC}"
    echo ""
    
    {
        echo "SBOM 分析报告"
        echo "============================================"
        echo "生成时间: $(date)"
        echo "SBOM 文件: $file"
        echo "格式: $format"
        echo ""
        
        generate_statistics "$file" "$format"
        
    } > "$report_file"
    
    echo "报告已保存到: $report_file"
    echo ""
}

# 主函数
main() {
    check_dependencies
    
    # 解析参数
    local sbom_file=""
    local format=""
    local do_report=0
    local do_vuln=0
    local do_license=0
    
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_help
                exit 0
                ;;
            -f|--format)
                format="$2"
                shift 2
                ;;
            -r|--report)
                do_report=1
                shift
                ;;
            -v|--vulnerabilities)
                do_vuln=1
                shift
                ;;
            -l|--licenses)
                do_license=1
                shift
                ;;
            *)
                sbom_file="$1"
                shift
                ;;
        esac
    done
    
    # 检查文件
    if [ -z "$sbom_file" ]; then
        echo -e "${RED}错误: 请提供 SBOM 文件${NC}"
        show_help
        exit 1
    fi
    
    if [ ! -f "$sbom_file" ]; then
        echo -e "${RED}错误: 文件不存在: $sbom_file${NC}"
        exit 1
    fi
    
    # 检测格式
    if [ -z "$format" ]; then
        format=$(detect_format "$sbom_file")
    fi
    
    # 验证 SBOM
    validate_sbom "$sbom_file" "$format"
    
    # 生成统计
    generate_statistics "$sbom_file" "$format"
    
    # 可选操作
    if [ $do_license -eq 1 ]; then
        analyze_licenses "$sbom_file" "$format"
    fi
    
    if [ $do_vuln -eq 1 ]; then
        scan_vulnerabilities "$sbom_file"
    fi
    
    if [ $do_report -eq 1 ]; then
        generate_report "$sbom_file" "$format"
    fi
    
    echo -e "${GREEN}🎉 完成！${NC}"
}

main "$@"
