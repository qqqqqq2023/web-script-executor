FROM python:3.9-alpine

WORKDIR /app

# 安装系统依赖 bash
RUN apk add --no-cache \
    bash \
    # 用于 free, ps 等命令
    procps \           
    # 用于 lscpu 等命令
    util-linux \       
    # 用于 who, hostname 等命令
    coreutils \        
    # 用于 ip 命令
    iproute2 \         
    # 用于 find 命令
    findutils \        
    # 用于 useradd, groupadd 等命令
    shadow \           
    # 用于服务管理
    openrc \           
    && rm -rf /var/cache/apk/*

# 更新pip和setuptools
# arm64架构下build，需要更新工具
# RUN pip install --upgrade pip setuptools wheel

# 安装依赖
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# 复制应用文件
COPY app.py .
COPY templates ./templates
# todo 复制测试脚本

# 创建 脚本 日志 配置 目录
RUN mkdir -p /app/script /app/log /app/config

EXPOSE 5000

CMD ["python", "app.py"]