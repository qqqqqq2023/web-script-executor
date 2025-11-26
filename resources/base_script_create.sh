#!/bin/bash

# create_all_test_scripts.sh - 创建所有测试脚本

SCRIPT_DIR="$1"

# 检查是否提供了目录参数
if [ -z "$SCRIPT_DIR" ]; then
    echo "错误：请指定要创建的目录路径"
    echo "用法: $0 /path/to/directory"
    exit 1
fi


# 创建脚本目录
mkdir -p "$SCRIPT_DIR"

# 系统信息检查脚本
cat > "$SCRIPT_DIR/system_info.sh" << 'EOF'
#!/bin/bash

# 系统信息检查脚本
# 作者: Linux Script Executor
# 描述: 收集并显示系统基本信息

echo "==========================================="
echo "        系统信息检查报告"
echo "==========================================="
echo "检查时间: $(date)"
echo ""

echo "1. 系统基本信息:"
echo "   主机名: $(hostname)"
echo "   操作系统: $(cat /etc/os-release | grep PRETTY_NAME | cut -d= -f2 | tr -d '\"' 2>/dev/null || echo "Alpine Linux")"
echo "   内核版本: $(uname -r)"
echo "   系统架构: $(uname -m)"
echo ""

echo "2. 系统运行状态:"
echo "   系统运行时间: $(uptime -p 2>/dev/null || echo "无法获取")"
echo "   当前登录用户: $(who | wc -l)"
echo "   平均负载: $(cat /proc/loadavg | awk '{print $1", "$2", "$3}')"
echo ""

echo "3. 内存使用情况:"
free -h | head -2
echo ""

echo "4. 磁盘使用情况:"
df -h / | tail -1
echo ""

echo "5. CPU信息:"
echo "   CPU型号: $(lscpu | grep "Model name" | cut -d: -f2 | sed 's/^ *//' 2>/dev/null || echo "无法获取")"
echo "   CPU核心数: $(nproc)"
echo ""

echo "6. 网络信息:"
echo "   IP地址: $(hostname -I | awk '{print $1}')"
echo "   默认网关: $(ip route | grep default | awk '{print $3}' 2>/dev/null || echo "无法获取")"
echo ""

echo "==========================================="
echo "检查完成!"
EOF

# 日志文件清理脚本
cat > "$SCRIPT_DIR/log_cleanup.sh" << 'EOF'
#!/bin/bash

# 日志文件清理脚本
# 作者: Linux Script Executor
# 描述: 清理旧的日志文件，释放磁盘空间

echo "==========================================="
echo "        日志文件清理工具"
echo "==========================================="
echo "开始时间: $(date)"
echo ""

# 设置保留天数
RETENTION_DAYS=7
echo "将清理超过 $RETENTION_DAYS 天的日志文件"
echo ""

# 清理系统日志目录
LOG_DIRS=(
    "/var/log"
    "/tmp"
    "/var/tmp"
)

TOTAL_CLEANED=0

for dir in "${LOG_DIRS[@]}"; do
    if [ -d "$dir" ]; then
        echo "正在清理目录: $dir"
        
        # 查找并删除超过保留期的日志文件
        CLEANED_COUNT=$(find "$dir" -name "*.log" -type f -mtime +$RETENTION_DAYS 2>/dev/null | wc -l)
        find "$dir" -name "*.log" -type f -mtime +$RETENTION_DAYS -delete 2>/dev/null
        
        # 查找并删除超过保留期的临时文件
        TEMP_CLEANED=$(find "$dir" -name "*.tmp" -type f -mtime +$RETENTION_DAYS 2>/dev/null | wc -l)
        find "$dir" -name "*.tmp" -type f -mtime +$RETENTION_DAYS -delete 2>/dev/null
        
        TOTAL_CLEANED=$((TOTAL_CLEANED + CLEANED_COUNT + TEMP_CLEANED))
        
        echo "   - 已清理日志文件: $CLEANED_COUNT 个"
        echo "   - 已清理临时文件: $TEMP_CLEANED 个"
    else
        echo "目录不存在: $dir"
    fi
    echo ""
done

# 清理用户缓存
echo "正在清理用户缓存..."
CACHE_CLEANED=$(find /home -name ".cache" -type d -exec find {} -type f -mtime +30 \; 2>/dev/null | wc -l)
find /home -name ".cache" -type d -exec find {} -type f -mtime +30 -delete \; 2>/dev/null
echo "   - 已清理用户缓存文件: $CACHE_CLEANED 个"
echo ""

echo "==========================================="
echo "清理完成!"
echo "总共清理文件: $TOTAL_CLEANED 个"
echo "完成时间: $(date)"
EOF

# 服务健康检查脚本
cat > "$SCRIPT_DIR/service_health.sh" << 'EOF'
#!/bin/bash

# 服务健康检查脚本
# 作者: Linux Script Executor
# 描述: 检查关键系统服务的运行状态

echo "==========================================="
echo "        服务健康检查报告"
echo "==========================================="
echo "检查时间: $(date)"
echo ""

# 定义要检查的关键服务
SERVICES=(
    "sshd"
    "nginx"
    "apache2"
    "mysql"
    "postgresql"
    "docker"
    "cron"
    "rsyslog"
)

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

TOTAL_SERVICES=${#SERVICES[@]}
RUNNING_SERVICES=0
STOPPED_SERVICES=0
NOT_INSTALLED=0

echo "检查的服务列表 ($TOTAL_SERVICES 个):"
echo "----------------------------------------"

for service in "${SERVICES[@]}"; do
    # 检查服务状态（适用于 Alpine 的 OpenRC）
    if rc-status 2>/dev/null | grep -q "$service"; then
        if rc-status | grep "$service" | grep -q "started"; then
            echo -e "   ✅ ${GREEN}$service${NC} - 运行中"
            RUNNING_SERVICES=$((RUNNING_SERVICES + 1))
        else
            echo -e "   ❌ ${RED}$service${NC} - 已停止"
            STOPPED_SERVICES=$((STOPPED_SERVICES + 1))
        fi
    else
        echo -e "   ⚠️ ${YELLOW}$service${NC} - 未安装"
        NOT_INSTALLED=$((NOT_INSTALLED + 1))
    fi
done

echo ""
echo "==========================================="
echo "检查摘要:"
echo "----------------------------------------"
echo -e "   运行中服务: ${GREEN}$RUNNING_SERVICES${NC}"
echo -e "   已停止服务: ${RED}$STOPPED_SERVICES${NC}"
echo -e "   未安装服务: ${YELLOW}$NOT_INSTALLED${NC}"
echo "   总检查服务: $TOTAL_SERVICES"
echo ""

# 显示系统资源使用情况
echo "系统资源状态:"
echo "----------------------------------------"
echo "   内存使用: $(free -h | awk 'NR==2{printf "%.2f/%.2f (%.2f%%)", $3,$2,$3*100/$2}')"
echo "   CPU负载: $(cat /proc/loadavg | awk '{print $1", "$2", "$3}')"
echo "   磁盘使用: $(df -h / | awk 'NR==2{print $5}')"

echo ""
echo "==========================================="
echo "健康检查完成!"
EOF

# 长时间运行脚本
cat > "$SCRIPT_DIR/long_running.sh" << 'EOF'
#!/bin/bash

# 长时间运行脚本
# 作者: Linux Script Executor
# 描述: 模拟长时间运行的任务，用于测试执行状态监控

echo "==========================================="
echo "        长时间运行任务模拟"
echo "==========================================="
echo "开始时间: $(date)"
echo "任务ID: $$"
echo ""

# 总步骤数
TOTAL_STEPS=10

echo "任务进度: 0/$TOTAL_STEPS (0%)"
echo ""

for step in $(seq 1 $TOTAL_STEPS); do
    echo "步骤 $step/$TOTAL_STEPS: 正在处理..."
    
    # 模拟任务处理时间 (3-8秒随机)
    sleep_time=$((3 + RANDOM % 6))
    echo "   预计耗时: ${sleep_time}秒"
    
    # 显示进度条
    percent=$((step * 100 / TOTAL_STEPS))
    bar_length=$((percent / 2))
    bar=$(printf "%-${bar_length}s" "=" | tr ' ' '=')
    space=$(printf "%-$((50 - bar_length))s")
    echo -ne "   [${bar}${space}] ${percent}%\r"
    
    # 实际等待
    sleep $sleep_time
    
    # 完成当前步骤
    echo -ne "   [${bar}${space}] ${percent}%"
    echo " - 完成"
    
    # 模拟步骤输出
    case $step in
        1)
            echo "   初始化系统环境..."
            ;;
        2)
            echo "   加载配置文件..."
            ;;
        3)
            echo "   验证依赖项..."
            ;;
        4)
            echo "   处理数据文件..."
            ;;
        5)
            echo "   执行计算任务..."
            ;;
        6)
            echo "   生成中间结果..."
            ;;
        7)
            echo "   优化输出格式..."
            ;;
        8)
            echo "   验证结果完整性..."
            ;;
        9)
            echo "   生成最终报告..."
            ;;
        10)
            echo "   清理临时文件..."
            ;;
    esac
    echo ""
done

echo "==========================================="
echo "任务完成!"
echo "结束时间: $(date)"
echo "总运行时间: ${SECONDS}秒"
echo ""

# 生成一些统计信息
echo "任务统计:"
echo "   - 处理步骤: $TOTAL_STEPS"
echo "   - 总耗时: ${SECONDS}秒"
echo "   - 平均每步: $(($SECONDS / $TOTAL_STEPS))秒"
echo "   - 内存使用峰值: $(ps -o rss= -p $$ | awk '{print $1/1024 " MB"}')"
echo "   - 退出状态: 0 (成功)"

echo "==========================================="
EOF

# 执行失败脚本
cat > "$SCRIPT_DIR/failing_script.sh" << 'EOF'
#!/bin/bash

# 执行失败脚本
# 作者: Linux Script Executor
# 描述: 模拟各种失败场景，用于测试错误处理

echo "==========================================="
echo "        失败场景模拟脚本"
echo "==========================================="
echo "开始时间: $(date)"
echo ""

# 随机选择失败类型
FAIL_TYPE=$((RANDOM % 5))

case $FAIL_TYPE in
    0)
        echo "失败类型: 权限不足"
        echo "正在尝试访问受保护的文件..."
        echo ""
        
        # 尝试访问受保护的文件
        cat /etc/shadow 2>/dev/null
        if [ $? -ne 0 ]; then
            echo "错误: 权限不足，无法访问 /etc/shadow"
            echo "请使用 root 权限运行此脚本"
            exit 1
        fi
        ;;
        
    1)
        echo "失败类型: 命令不存在"
        echo "正在尝试执行不存在的命令..."
        echo ""
        
        # 尝试执行不存在的命令
        some_nonexistent_command
        if [ $? -ne 0 ]; then
            echo "错误: 命令 'some_nonexistent_command' 不存在"
            echo "请安装必要的软件包"
            exit 2
        fi
        ;;
        
    2)
        echo "失败类型: 文件不存在"
        echo "正在尝试访问不存在的文件..."
        echo ""
        
        # 尝试访问不存在的文件
        filename="/tmp/nonexistent_file_$(date +%s).txt"
        echo "尝试访问文件: $filename"
        cat "$filename"
        if [ $? -ne 0 ]; then
            echo "错误: 文件 '$filename' 不存在"
            echo "请确保文件路径正确"
            exit 3
        fi
        ;;
        
    3)
        echo "失败类型: 语法错误"
        echo "正在执行包含语法错误的代码..."
        echo ""
        
        # 故意制造语法错误
        echo "执行有问题的代码块..."
        if [ 1 -eq 1 ]; then
            echo "这个代码块没有问题"
        fi
        
        # 语法错误
        if [ 1 -eq 1 ]
        then
            echo "缺少结束标记"
        # 故意缺少 fi
        
        echo "错误: 脚本包含语法错误"
        exit 4
        ;;
        
    4)
        echo "失败类型: 资源不足"
        echo "正在模拟内存不足的情况..."
        echo ""
        
        # 尝试分配大量内存
        echo "尝试分配 10GB 内存..."
        python3 -c "
import sys
try:
    # 尝试分配大量内存
    huge_list = [0] * (10 * 1024 * 1024 * 1024)  # 10GB
    print('内存分配成功')
except MemoryError:
    print('错误: 内存不足，无法完成操作')
    sys.exit(5)
" 2>/dev/null || exit 5
        ;;
esac

echo ""
echo "==========================================="
echo "脚本意外结束"
echo "退出代码: $FAIL_TYPE"
echo "结束时间: $(date)"
EOF

# 添加执行权限
chmod +x "$SCRIPT_DIR"/*.sh

echo "所有测试脚本已创建到 $SCRIPT_DIR 目录"
echo ""
echo "可用脚本:"
echo "  - system_info.sh: 系统信息检查"
echo "  - log_cleanup.sh: 日志清理工具"
echo "  - service_health.sh: 服务健康检查"
echo "  - long_running.sh: 长时间运行任务 (用于测试执行状态)"
echo "  - failing_script.sh: 失败场景模拟 (用于测试错误处理)"