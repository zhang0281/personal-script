#!/usr/bin/env bash

echo "正在查询本地所有镜像的详细架构信息..."
echo "------------------------------------------------------------"
# 设置表头
printf "%-50s %-20s %-15s\n" "REPOSITORY:TAG" "IMAGE ID" "ARCHITECTURE"
echo "------------------------------------------------------------"

# 使用 docker images --format 来获取每个独立镜像的 ID, Repository, 和 Tag
# 然后用 while read 逐行处理，这样最安全可靠
docker images --format '{{.ID}}\t{{.Repository}}\t{{.Tag}}' | while IFS=$'\t' read -r image_id repo tag; do
  # 跳过那些没有标签的镜像 (<none>)
  if [ "$tag" == "<none>" ]; then
    continue
  fi

  # 使用唯一的 IMAGE ID 来 inspect，这样结果就是精确的
  arch=$(docker inspect --format '{{.Architecture}}' "$image_id")

  # 格式化输出，让其对齐
  printf "%-50s %-20s %-15s\n" "$repo:$tag" "$image_id" "$arch"
done

echo "------------------------------------------------------------"
echo "查询完毕。"
