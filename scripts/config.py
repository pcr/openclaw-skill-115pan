#!/usr/bin/env python3
"""115 网盘配置管理"""

import os
import subprocess
import json

def get_config():
    """获取客户端配置"""
    client_id = os.environ.get("ONEFIVEONE_CLIENT_ID", "")
    client_secret = os.environ.get("ONEFIVEONE_CLIENT_SECRET", "")
    
    # 尝试从 OpenClaw 配置读取
    try:
        result = subprocess.run(
            ["openclaw", "config", "get", "skills.entries.115pan.client_id"],
            capture_output=True, text=True, timeout=10
        )
        if result.returncode == 0 and result.stdout.strip():
            client_id = result.stdout.strip()
    except:
        pass
    
    try:
        result = subprocess.run(
            ["openclaw", "config", "get", "skills.entries.115pan.client_secret"],
            capture_output=True, text=True, timeout=10
        )
        if result.returncode == 0 and result.stdout.strip():
            client_secret = result.stdout.strip()
    except:
        pass
    
    return client_id, client_secret

def set_config(client_id, client_secret):
    """设置客户端配置"""
    os.environ["ONEFIVEONE_CLIENT_ID"] = client_id
    os.environ["ONEFIVEONE_CLIENT_SECRET"] = client_secret
    
    # 保存到 OpenClaw 配置
    try:
        subprocess.run(
            ["openclaw", "config", "set", "skills.entries.115pan.client_id", client_id],
            capture_output=True, timeout=10
        )
        subprocess.run(
            ["openclaw", "config", "set", "skills.entries.115pan.client_secret", client_secret],
            capture_output=True, timeout=10
        )
        print("✅ 配置已保存到 OpenClaw")
    except Exception as e:
        print(f"⚠️  保存到 OpenClaw 失败: {e}")
        print("请手动设置环境变量或配置文件")

if __name__ == "__main__":
    import sys
    if len(sys.argv) > 2:
        set_config(sys.argv[1], sys.argv[2])
    else:
        client_id, client_secret = get_config()
        print(f"Client ID: {client_id[:20] if client_id else '未配置'}...")
        print(f"Client Secret: {client_secret[:10] if client_secret else '未配置'}...")
