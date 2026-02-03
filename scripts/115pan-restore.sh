#!/usr/bin/env python3
"""115 网盘回收站还原"""

import sys
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from 115pan_client import OAuth2Client, TrashAPI
from config import get_config

def main():
    file_id = sys.argv[1] if len(sys.argv) > 1 else ""
    
    if not file_id:
        print("用法: ./115pan-restore.sh <file_id>")
        sys.exit(1)
    
    print(f"\n♻️  还原文件: {file_id}")
    print("═" * 60)
    
    client_id, client_secret = get_config()
    client = OAuth2Client(client_id, client_secret)
    api = TrashAPI(client)
    
    result = api.restore(file_id)
    
    if result and result.get("state"):
        print("✅ 已还原到原位置")
    else:
        print(f"❌ 还原失败: {result}")
    
    print("═" * 60)

if __name__ == "__main__":
    main()
