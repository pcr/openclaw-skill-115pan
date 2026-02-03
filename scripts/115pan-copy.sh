#!/usr/bin/env python3
"""115 网盘文件复制"""

import sys
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from 115pan_client import OAuth2Client, FilesAPI
from config import get_config

def main():
    file_id = sys.argv[1] if len(sys.argv) > 1 else ""
    target_id = sys.argv[2] if len(sys.argv) > 2 else "0"
    
    if not file_id:
        print("用法: ./115pan-copy.sh <file_id> <目标文件夹ID>")
        print("示例: ./115pan-copy.sh 123456 789012")
        sys.exit(1)
    
    print(f"\n📋 复制文件: {file_id}")
    print(f"   目标: {target_id}")
    print("═" * 60)
    
    client_id, client_secret = get_config()
    client = OAuth2Client(client_id, client_secret)
    api = FilesAPI(client)
    
    result = api.copy(file_id, target_id)
    
    if result and result.get("state"):
        print("✅ 复制成功！")
    else:
        print(f"❌ 复制失败: {result}")
    
    print("═" * 60)

if __name__ == "__main__":
    main()
