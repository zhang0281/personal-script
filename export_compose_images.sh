#!/bin/bash
# --- 配置区 ---
# 1. Docker Compose 文件路径（支持绝对/相对路径）
COMPOSE_FILE="docker-compose.yml"

# 2. 设置导出文件存放的目录
EXPORT_DIR="exported_docker_images"

# 3. 是否仅导出包含特定标签的服务（留空则导出所有未注释服务）
# 示例: FILTER_LABEL="env=prod" 仅导出labels包含env=prod的服务
FILTER_LABEL=""

# --- 脚本主体 ---

# 启用严格模式：报错立即退出、未定义变量报错、管道失败整体报错
set -euo pipefail

# ===================== 依赖检查 =====================
check_dependencies() {
    # 检查Docker是否运行
    if ! docker info > /dev/null 2>&1; then
        echo "❌ Docker守护进程未运行，请先启动Docker。"
        exit 1
    fi

    # 检查压缩工具
    if command -v pigz &> /dev/null; then
        COMPRESSOR="pigz"
        echo "✅ 检测到 pigz，将使用多核加速压缩。"
    else
        COMPRESSOR="gzip"
        echo "⚠️ 未检测到 pigz，将使用单核 gzip 压缩。安装命令: sudo apt install pigz"
    fi

    # 检查YAML解析工具yq
    if ! command -v yq &> /dev/null; then
        echo "❌ 缺少依赖工具 yq，请先安装！"
        echo "安装命令: wget https://github.com/mikefarah/yq/releases/latest/download/yq_linux_amd64 -O /usr/bin/yq && chmod +x /usr/bin/yq"
        exit 1
    fi

    # 检查jq
    if ! command -v jq &> /dev/null; then
        echo "❌ 缺少依赖工具 jq，请先安装！"
        echo "Ubuntu/Debian: sudo apt install jq | CentOS/RHEL: sudo yum install jq"
        exit 1
    fi

    # 检查Compose文件是否存在
    if [ ! -f "$COMPOSE_FILE" ]; then
        echo "❌ Docker Compose文件不存在: $COMPOSE_FILE"
        exit 1
    fi
}

# ===================== 解析Compose文件 =====================
parse_compose_services() {
    echo -e "\n📝 正在解析Compose文件: $COMPOSE_FILE" >&2
    echo "------------------------------------------------" >&2

    # 创建临时 jq 脚本文件以避免 shell 转义问题
    local jq_script=$(mktemp)
    cat > "$jq_script" <<'JQSCRIPT'
.services | to_entries[] |
select(.value.image != null) |
(if $filter_label != "" then
    select(.value.labels | to_entries[] | "\(.key)=\(.value)" | contains($filter_label))
 else . end) |
{
    name: .key,
    image: .value.image,
    labels: [(.value.labels // {}) | to_entries[] | "\(.key)=\(.value)"] | join(",")
} |
"\(.name)|\(.image)|\(.labels)"
JQSCRIPT

    # 核心解析逻辑：提取未注释、有image的服务，支持标签过滤
    parsed_services=$(yq -o json "$COMPOSE_FILE" | jq -r --arg filter_label "$FILTER_LABEL" -f "$jq_script")

    # 清理临时文件
    rm -f "$jq_script"

    # 检查是否解析到服务
    if [ -z "$parsed_services" ]; then
        echo "⚠️ 未找到符合条件的服务（未注释+包含image字段）" >&2
        exit 0
    fi

    # 输出解析结果到 stderr，避免污染返回值
    echo "✅ 解析到以下服务：" >&2
    while IFS="|" read -r name image labels; do
        echo "  服务名: $name | 镜像: $image | 标签: ${labels:-无}" >&2
    done <<< "$parsed_services"

    # 只返回服务列表数据
    echo "$parsed_services"
}

# ===================== 导出镜像 =====================
export_image() {
    local service_name="$1"
    local image="$2"
    local labels="$3"

    # 生成安全文件名（和你的参考脚本规则一致：/替换为_，:替换为-）
    filename=$(echo "$image" | sed 's|/|_|g; s|:|-|g').tar
    filepath="$EXPORT_DIR/$filename"

    echo -e "\n🚀 正在导出服务[$service_name]的镜像: $image"

    # 检查镜像是否存在
    if ! docker image inspect "$image" > /dev/null 2>&1; then
        echo "  ⚠️ 镜像 '$image' 在本地不存在，已跳过。"
        return 1
    fi

    # 执行导出+压缩（和你的参考脚本逻辑一致）
    if docker save "$image" | $COMPRESSOR > "$filepath.gz"; then
        # 计算文件大小
        file_size=$(du -h "$filepath.gz" | awk '{print $1}')
        echo "  ✅ 导出成功！文件: $filepath.gz (大小: $file_size)"
    else
        echo "  ❌ 导出失败！"
        rm -f "$filepath.gz" # 清理不完整文件
        return 1
    fi
}

# ===================== 主流程 =====================
main() {
    # 前置检查
    check_dependencies

    # 创建导出目录
    mkdir -p "$EXPORT_DIR"

    # 解析Compose服务
    services=$(parse_compose_services)

    echo -e "\n📦 开始导出镜像..."
    echo "------------------------------------------------"

    # 遍历解析到的服务，逐个导出
    while IFS="|" read -r service_name image labels; do
        export_image "$service_name" "$image" "$labels"
    done <<< "$services"

    # 最终提示
    echo -e "\n🎉 所有镜像处理完成！"
    echo "📂 导出目录: $(realpath "$EXPORT_DIR")"
}

# 启动主流程
main
