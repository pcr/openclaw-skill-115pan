#!/usr/bin/env python3
"""115 网盘回收站"""

import sys
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from 115pan_client import OAuth2Client, TrashAPI
from config import get_config

def format_size(size_bytes):
    for unit in ['B', 'KB', 'MB', 'GB', 'TB']:
        if size_bytes < 1024:
            return f"{size_bytes:.2f} {unit}"
        size_bytes /= 1024
    return f"{size_bytes:.2f} PB"

def main():
    page = int(sys.argv[1]) if len(sys.argv) > 1 and sys.argv[1].isdigit() else 1
    
    print(f"\n🗑️  回收站 (第{page}页)")
    print("═" * 60)
    
    client_id, client_secret = get_config()
    client = OAuth2Client(client_id, client_secret)
    api = TrashAPI(client)
    
    result = api.list(page=page)
    
    if not result or result.get("state") != True:
        print("❌ 获取失败")
        sys.exit(1)
    
    files = result.get("data", [])
    if not files:
        print("📭 回收站是空的")
        sys.exit(0)
    
    print(f"📦 共 {len(files)} 个文件\n")
    
    for i, f in enumerate(files, 1):
        file_id = str(f.get("file_id", ""))
        name = f.get("file_name", "未知")
        size = f.get("size", 0)
        deleted = f.get("delete_time", "")
        
        print(f"{i:2}. {name}")
        print(f"    ID: {file_id}")
        print(f"    大小: {format_size(size)}")
        print(f"    删除时间: {deleted}")
        print()
    
    print("═" * 60)
    print("还原: ./115pan-restore.sh <file_id>")
    print("清空: ./115pan-trash-clean.sh")

if __name__ == "__main__":
    main()
