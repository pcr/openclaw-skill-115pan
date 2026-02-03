#!/usr/bin/env python3
"""115 网盘文件重命名"""

import sys
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from 115pan_client import OAuth2Client, FilesAPI
from config import get_config

def main():
    file_id = sys.argv[1] if len(sys.argv) > 1 else ""
    new_name = sys.argv[2] if len(sys.argv) > 2 else ""
    
    if not file_id or not new_name:
        print("用法: ./115pan-rename.sh <file_id> <新文件名>")
        sys.exit(1)
    
    print(f"\n✏️  重命名: {file_id}")
    print(f"   新名称: {new_name}")
    print("═" * 60)
    
    client_id, client_secret = get_config()
    client = OAuth2Client(client_id, client_secret)
    api = FilesAPI(client)
    
    result = api.rename(file_id, new_name)
    
    if result and result.get("state"):
        print("✅ 重命名成功！")
    else:
        print(f"❌ 重命名失败: {result}")
    
    print("═" * 60)

if __name__ == "__main__":
    main()
