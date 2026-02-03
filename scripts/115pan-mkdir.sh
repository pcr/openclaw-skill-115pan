#!/usr/bin/env python3
"""115 网盘新建文件夹"""

import sys
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from 115pan_client import OAuth2Client, FilesAPI
from config import get_config

def main():
    name = sys.argv[1] if len(sys.argv) > 1 else ""
    parent_id = "0"
    
    # 解析参数
    for i, arg in enumerate(sys.argv[2:], 2):
        if arg == "--parent" and i < len(sys.argv) - 1:
            parent_id = sys.argv[i + 1]
    
    if not name:
        print("用法: ./115pan-mkdir.sh <文件夹名> [--parent parent_id]")
        print("示例:")
        print("       ./115pan-mkdir.sh 电影")
        print("       ./115pan-mkdir.sh 动作片 --parent 123456")
        sys.exit(1)
    
    print(f"\n📁 新建文件夹: {name}")
    print(f"   父目录: {parent_id}")
    print("═" * 60)
    
    client_id, client_secret = get_config()
    client = OAuth2Client(client_id, client_secret)
    api = FilesAPI(client)
    
    result = api.create(parent_id, name, is_file=0)
    
    if result and result.get("state"):
        print(f"✅ 创建成功！")
        print(f"   新文件夹ID: {result.get('file_id')}")
    else:
        print(f"❌ 创建失败: {result}")
    
    print("═" * 60)

if __name__ == "__main__":
    main()
