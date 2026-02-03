#!/usr/bin/env python3
"""115 网盘清空回收站"""

import sys
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from 115pan_client import OAuth2Client, TrashAPI
from config import get_config

def main():
    print("\n🧹 清空回收站")
    print("⚠️  此操作不可恢复！")
    print("═" * 60)
    
    client_id, client_secret = get_config()
    client = OAuth2Client(client_id, client_secret)
    api = TrashAPI(client)
    
    confirm = input("确认清空回收站? (输入 y 确认): ")
    if confirm.lower() != 'y':
        print("已取消")
        sys.exit(0)
    
    result = api.clean()
    
    if result and result.get("state"):
        print("✅ 回收站已清空")
    else:
        print(f"❌ 清空失败: {result}")
    
    print("═" * 60)

if __name__ == "__main__":
    main()
