#!/bin/bash

# docker 构建命令

TAG="$1"

# 检查参数
if [ -z "$TAG" ]; then
    echo "错误：请指定 TAG "
    echo "用法: $0 web-script-executor:20251126"
    exit 1
fi

docker build -t $TAG .

