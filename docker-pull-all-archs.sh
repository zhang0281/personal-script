#!/usr/bin/env bash

# --- **修改点** ---
# 脚本功能：下载一个镜像的 amd64 (x64) 和 arm64 (aarch64) 架构
# amd64 镜像使用原标签（例如 latest），arm64 镜像使用带架构后缀的标签（例如 latest-arm64）
if [ -z "$1" ]; then
  echo "用法: $0 <image_name>:<tag>"
  echo "例如: $0 nginx:latest"
  exit 1
fi

IMAGE_WITH_TAG=$1

# 如果镜像名称不包含标签，添加 :latest
if [[ "$IMAGE_WITH_TAG" != *":"* ]]; then
  IMAGE_WITH_TAG="${IMAGE_WITH_TAG}:latest"
fi

if ! command -v jq &> /dev/null; then
    echo "错误: jq 未安装。"
    exit 1
fi

echo "正在查询镜像 $IMAGE_WITH_TAG 支持的 amd64 和 arm64 平台..."

# --- **核心修改点** ---
# 在 jq 的 select 语句中增加了对 architecture 的筛选
PLATFORMS=$(docker manifest inspect $IMAGE_WITH_TAG | jq -r '.manifests[].platform | select(.os == "linux" and (.architecture == "amd64" or .architecture == "arm64")) | .os + "/" + .architecture + if .variant then "/" + .variant else "" end')

if [ -z "$PLATFORMS" ]; then
    # --- **修改点** ---
    # 优化了未找到平台时的提示信息
    echo "无法在 $IMAGE_WITH_TAG 中找到支持的 amd64 或 arm64 平台信息。"
    exit 1
fi

echo "找到以下目标平台:"
echo "$PLATFORMS"
echo "-------------------------------------"

# 提取镜像名和标签部分
IMAGE_NAME="${IMAGE_WITH_TAG%:*}"
TAG_NAME="${IMAGE_WITH_TAG#*:}"

for PLATFORM in $PLATFORMS
do
  echo "正在拉取平台: $PLATFORM ..."

  # 创建一个清晰的架构标签，例如将 'linux/arm64/v8' 变成 'arm64v8'
  ARCH_TAG=$(echo "$PLATFORM" | cut -d'/' -f2- | tr -d '/' )

  # 为每个架构创建临时标签（带架构后缀）
  TEMP_TAG="${IMAGE_NAME}:${TAG_NAME}-${ARCH_TAG}"

  docker pull --platform $PLATFORM $IMAGE_WITH_TAG

  # 拉取完成后，原始标签会指向刚刚下载的镜像
  # 获取它的 IMAGE ID
  IMAGE_ID=$(docker inspect --format='{{.Id}}' $IMAGE_WITH_TAG)

  echo "为 IMAGE ID $IMAGE_ID 打上临时标签: $TEMP_TAG"
  docker tag $IMAGE_ID $TEMP_TAG

  echo "拉取并标记 $PLATFORM 完成。"
  echo "-------------------------------------"
done

echo ""
echo "开始处理最终标签..."
echo "-------------------------------------"

# 处理 amd64：将 latest-amd64 重命名为 latest
AMD64_TAG="${IMAGE_NAME}:${TAG_NAME}-amd64"
if docker image inspect $AMD64_TAG &> /dev/null; then
  echo "将 $AMD64_TAG 重命名为 $IMAGE_WITH_TAG"
  AMD64_IMAGE_ID=$(docker inspect --format='{{.Id}}' $AMD64_TAG)
  docker tag $AMD64_IMAGE_ID $IMAGE_WITH_TAG
  docker rmi $AMD64_TAG
  echo "已删除临时标签 $AMD64_TAG"
else
  echo "警告: 未找到 amd64 架构的镜像"
fi

echo "-------------------------------------"

# 处理 arm64：将 latest-arm64v8 或 latest-arm64 重命名为 latest-arm64
for ARM64_VARIANT in "arm64v8" "arm64"; do
  ARM64_TEMP_TAG="${IMAGE_NAME}:${TAG_NAME}-${ARM64_VARIANT}"
  ARM64_FINAL_TAG="${IMAGE_NAME}:${TAG_NAME}-arm64"

  if docker image inspect $ARM64_TEMP_TAG &> /dev/null; then
    if [[ "$ARM64_TEMP_TAG" != "$ARM64_FINAL_TAG" ]]; then
      echo "将 $ARM64_TEMP_TAG 重命名为 $ARM64_FINAL_TAG"
      ARM64_IMAGE_ID=$(docker inspect --format='{{.Id}}' $ARM64_TEMP_TAG)
      docker tag $ARM64_IMAGE_ID $ARM64_FINAL_TAG
      docker rmi $ARM64_TEMP_TAG
      echo "已删除临时标签 $ARM64_TEMP_TAG"
    else
      echo "$ARM64_FINAL_TAG 已经是最终标签，无需重命名"
    fi
    break
  fi
done

if ! docker image inspect "${IMAGE_NAME}:${TAG_NAME}-arm64" &> /dev/null; then
  echo "警告: 未找到 arm64 架构的镜像"
fi

echo "-------------------------------------"
echo ""
echo "✅ 所有目标平台的镜像已下载并标记完毕！"
echo ""
echo "最终标签："
echo "  - $IMAGE_WITH_TAG (amd64 架构，默认)"
echo "  - ${IMAGE_NAME}:${TAG_NAME}-arm64 (arm64 架构)"
echo ""
echo "使用 'docker images ${IMAGE_NAME}' 查看结果。"
