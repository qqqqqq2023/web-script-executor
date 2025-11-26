import os
import json
import subprocess
import threading
import time
import uuid
from datetime import datetime
from flask import Flask, render_template, request, jsonify

app = Flask(__name__)

# 配置路径
SCRIPT_DIR = "/app/script"
LOG_DIR = "/app/log"
CONFIG_FILE = "/app/config/scripts_config.json"

# 执行状态存储
executions = {}

# 脚本配置管理
def load_script_config():
    """加载脚本配置文件"""
    default_config = {
        "scripts": {}
    }
    
    try:
        if os.path.exists(CONFIG_FILE):
            with open(CONFIG_FILE, 'r', encoding='utf-8') as f:
                return json.load(f)
        else:
            # 如果配置文件不存在，创建默认配置
            os.makedirs(os.path.dirname(CONFIG_FILE), exist_ok=True)
            with open(CONFIG_FILE, 'w', encoding='utf-8') as f:
                json.dump(default_config, f, ensure_ascii=False, indent=2)
            return default_config
    except Exception as e:
        print(f"加载配置文件失败: {e}")
        return default_config

def save_script_config(config):
    """保存脚本配置"""
    try:
        with open(CONFIG_FILE, 'w', encoding='utf-8') as f:
            json.dump(config, f, ensure_ascii=False, indent=2)
        return True
    except Exception as e:
        print(f"保存配置文件失败: {e}")
        return False

def run_script(script_name, execution_id):
    """在后台线程中运行脚本"""
    script_path = os.path.join(SCRIPT_DIR, script_name)
    log_path = os.path.join(LOG_DIR, f"{execution_id}.log")
    
    # 更新状态为运行中
    executions[execution_id]["status"] = "running"
    executions[execution_id]["start_time"] = int(time.time())
    executions[execution_id]["message"] = "脚本开始执行"
    
    try:
        # 检查脚本是否存在且可执行
        if not os.path.isfile(script_path):
            raise FileNotFoundError(f"脚本文件不存在: {script_path}")
        
        if not os.access(script_path, os.X_OK):
            # 尝试添加执行权限
            os.chmod(script_path, 0o755)
        
        # 执行脚本并记录日志
        with open(log_path, 'w') as log_file:
            process = subprocess.Popen(
                ["/bin/bash", script_path],
                stdout=log_file,
                stderr=subprocess.STDOUT,
                text=True,
                cwd=SCRIPT_DIR  # 在脚本目录中执行
            )
            
            # 记录进程ID以便后续管理
            executions[execution_id]["pid"] = process.pid
            
            # 等待脚本完成
            return_code = process.wait()
            
            # 更新执行状态
            executions[execution_id]["end_time"] = int(time.time())
            executions[execution_id]["return_code"] = return_code
            
            if return_code == 0:
                executions[execution_id]["status"] = "completed"
                executions[execution_id]["message"] = "脚本执行成功"
            else:
                executions[execution_id]["status"] = "error"
                executions[execution_id]["message"] = f"脚本执行失败，返回码: {return_code}"
                
    except Exception as e:
        # 记录异常
        error_msg = f"执行脚本时发生错误: {str(e)}"
        executions[execution_id]["status"] = "error"
        executions[execution_id]["message"] = error_msg
        executions[execution_id]["end_time"] = int(time.time())
        
        try:
            with open(log_path, 'w') as log_file:
                log_file.write(error_msg)
        except:
            pass

@app.route('/')
def index():
    """主页面"""
    return render_template('index.html')

@app.route('/scripts')
def list_scripts():
    """获取可用脚本列表及其配置"""
    try:
        config = load_script_config()
        scripts_info = []
        
        # 获取实际存在的脚本文件
        if os.path.exists(SCRIPT_DIR):
            script_files = [f for f in os.listdir(SCRIPT_DIR) 
                           if f.endswith('.sh') and os.path.isfile(os.path.join(SCRIPT_DIR, f))]
        else:
            script_files = []
        
        # 找出已有配置中的最大seq值
        max_seq = 0
        for script_file in config["scripts"]:
            script_config = config["scripts"][script_file]
            if "seq" in script_config and script_config["seq"] > max_seq:
                max_seq = script_config["seq"]
        
        # 合并配置和实际文件
        for script_file in script_files:
            if script_file in config["scripts"]:
                script_info = config["scripts"][script_file].copy()
                script_info["id"] = script_file
                # 确保已有配置包含seq字段
                if "seq" not in script_info:
                    max_seq += 1
                    script_info["seq"] = max_seq
                scripts_info.append(script_info)
            else:
                # 对于没有配置的脚本，创建默认配置，seq为下一个序号
                max_seq += 1
                scripts_info.append({
                    "id": script_file,
                    "name": script_file.replace('.sh', '').replace('_', ' ').title(),
                    "alias": script_file.replace('.sh', ''),
                    "icon": "fas fa-file-code",
                    "description": "自定义脚本",
                    "seq": max_seq
                })
        
        # 按照seq字段排序
        scripts_info.sort(key=lambda x: x.get("seq", 9999))
        
        return jsonify(scripts_info)
    except Exception as e:
        print(f"获取脚本列表失败: {e}")
        return jsonify([])
# @app.route('/add-script', methods=['POST'])
# def add_script():
#     """添加新脚本"""
#     try:
#         # 获取表单数据
#         script_name = request.form.get('name')
#         script_file = request.files.get('file')
#         icon = request.form.get('icon', 'fas fa-file-code')
        
#         if not script_name or not script_file:
#             return jsonify({"success": False, "message": "脚本名称和文件不能为空"})
        
#         # 确保文件名以.sh结尾
#         filename = script_file.filename
#         if not filename.endswith('.sh'):
#             filename += '.sh'
        
#         # 保存脚本文件
#         script_path = os.path.join(SCRIPT_DIR, filename)
#         script_file.save(script_path)
        
#         # 添加执行权限
#         os.chmod(script_path, 0o755)
        
#         # 更新配置文件
#         config = load_script_config()
#         config["scripts"][filename] = {
#             "name": script_name,
#             "alias": script_name,
#             "icon": icon,
#             "description": "用户添加的脚本"
#         }
#         save_script_config(config)
        
#         return jsonify({
#             "success": True, 
#             "message": "脚本添加成功"
#         })
#     except Exception as e:
#         print(f"添加脚本失败: {e}")
#         return jsonify({"success": False, "message": f"添加脚本失败: {str(e)}"})

@app.route('/execute', methods=['POST'])
def execute_script():
    """执行选定的脚本"""
    data = request.json
    script_name = data.get('script')
    
    if not script_name:
        return jsonify({"success": False, "message": "未指定脚本"})
    
    script_path = os.path.join(SCRIPT_DIR, script_name)
    
    # 检查脚本是否存在
    if not os.path.isfile(script_path):
        return jsonify({"success": False, "message": "脚本不存在"})
    
    # 生成执行ID (时间戳_脚本名_随机数)
    import random
    execution_id = f"{int(time.time())}_{script_name}_{random.randint(1000,9999)}"
    
    # 获取脚本配置用于显示
    config = load_script_config()
    script_display_name = script_name
    if script_name in config["scripts"]:
        script_display_name = config["scripts"][script_name].get("name", script_name)
    
    # 记录执行信息
    executions[execution_id] = {
        "script": script_name,
        "script_display_name": script_display_name,
        "start_time": int(time.time()),
        "status": "pending",
        "message": "等待执行"
    }
    
    # 在后台线程中执行脚本
    thread = threading.Thread(target=run_script, args=(script_name, execution_id))
    thread.daemon = True
    thread.start()
    
    return jsonify({
        "success": True, 
        "execution_id": execution_id,
        "message": "脚本已开始执行"
    })

@app.route('/status/<execution_id>')
def get_status(execution_id):
    """获取执行状态"""
    if execution_id not in executions:
        return jsonify({"error": "执行ID不存在"}), 404
    
    execution_info = executions[execution_id].copy()
    
    # 计算执行时长
    if execution_info["status"] == "running":
        execution_info["duration"] = int(time.time()) - execution_info["start_time"]
    elif "end_time" in execution_info:
        execution_info["duration"] = execution_info["end_time"] - execution_info["start_time"]
    else:
        execution_info["duration"] = 0
    
    return jsonify(execution_info)

@app.route('/history')
def get_history():
    """获取执行历史"""
    try:
        # 只返回最近的20条记录，按开始时间倒序
        history = []
        for exec_id, exec_info in executions.items():
            if exec_info["status"] in ["completed", "error"]:
                # 计算执行时长
                duration = 0
                if "end_time" in exec_info:
                    duration = exec_info["end_time"] - exec_info["start_time"]
                elif exec_info["status"] == "running":
                    duration = int(time.time()) - exec_info["start_time"]
                
                history.append({
                    "execution_id": exec_id,
                    "script": exec_info["script_display_name"],
                    "status": exec_info["status"],
                    "start_time": exec_info["start_time"],
                    "message": exec_info.get("message", ""),
                    "duration": duration
                })
        
        # 按开始时间倒序排列（最新的在前面）
        history.sort(key=lambda x: x["start_time"], reverse=True)
        
        # 限制返回数量
        return jsonify(history[:20])
    except Exception as e:
        print(f"获取历史记录失败: {e}")
        return jsonify([])

@app.route('/running')
def get_running_scripts():
    """获取正在执行的脚本列表"""
    try:
        running_scripts = []
        for exec_id, exec_info in executions.items():
            if exec_info["status"] == "running":
                # 计算执行时长
                duration = int(time.time()) - exec_info["start_time"]
                
                running_scripts.append({
                    "execution_id": exec_id,
                    "script": exec_info["script_display_name"],
                    "start_time": exec_info["start_time"],
                    "message": exec_info.get("message", ""),
                    "duration": duration
                })
        
        # 按开始时间倒序排列
        running_scripts.sort(key=lambda x: x["start_time"], reverse=True)
        
        return jsonify(running_scripts)
    except Exception as e:
        print(f"获取运行中脚本失败: {e}")
        return jsonify([])

@app.route('/log/<execution_id>')
def get_execution_log(execution_id):
    """获取执行日志"""
    try:
        # 检查执行记录是否存在
        if execution_id not in executions:
            return jsonify({"error": "执行记录不存在"}), 404
        
        # 日志文件路径
        log_path = os.path.join(LOG_DIR, f"{execution_id}.log")
        
        # 检查日志文件是否存在
        if not os.path.exists(log_path):
            return jsonify({"error": "日志文件不存在"}), 404
        
        # 读取日志内容
        with open(log_path, 'r', encoding='utf-8') as f:
            log_content = f.read()
        
        return jsonify({
            "execution_id": execution_id,
            "script": executions[execution_id]["script"],
            "log": log_content
        })
    except Exception as e:
        print(f"获取日志失败: {e}")
        return jsonify({"error": "获取日志失败"}), 500

def cleanup_old_executions():
    """清理旧的执行记录，防止内存占用过多"""
    current_time = time.time()
    # 保留最近24小时的执行记录
    max_age = 24 * 60 * 60
    
    execution_ids_to_remove = []
    for exec_id, exec_info in executions.items():
        if current_time - exec_info["start_time"] > max_age:
            execution_ids_to_remove.append(exec_id)
    
    for exec_id in execution_ids_to_remove:
        del executions[exec_id]

# 启动定时清理任务
def start_cleanup_task():
    """启动定时清理任务"""
    def cleanup_loop():
        while True:
            time.sleep(3600)  # 每小时清理一次
            cleanup_old_executions()
    
    thread = threading.Thread(target=cleanup_loop)
    thread.daemon = True
    thread.start()

if __name__ == '__main__':
    # 确保必要的目录存在
    os.makedirs(SCRIPT_DIR, exist_ok=True)
    os.makedirs(LOG_DIR, exist_ok=True)
    os.makedirs(os.path.dirname(CONFIG_FILE), exist_ok=True)
    
    # 加载脚本配置
    load_script_config()
    
    # 启动清理任务
    start_cleanup_task()
    
    print("Linux脚本执行器启动成功!")
    print(f"脚本目录: {SCRIPT_DIR}")
    print(f"脚本配置: {CONFIG_FILE}")
    print(f"日志目录: {LOG_DIR}")
    print("服务地址: http://0.0.0.0:5000")
    
    app.run(host='0.0.0.0', port=5000, debug=False)