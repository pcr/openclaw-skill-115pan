#!/usr/bin/env python3
"""115 网盘 OAuth2 授权"""

import sys
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from 115pan_client import OAuth2Client
from config import get_config

def main():
    print("\n📱 115 网盘 OAuth2 授权")
    print("═" * 50)
    
    # 获取配置
    client_id, client_secret = get_config()
    
    if not client_id or not client_secret:
        print("❌ 未配置客户端凭证！")
        print("\n请先配置 Client ID 和 Client Secret：")
        print("")
        print("1. 访问 https://115yun.com/open")
        print("2. 注册开发者账号，创建应用")
        print("3. 获取 client_id 和 client_secret")
        print("")
        print("4. 执行配置命令：")
        print("   openclaw config set skills.entries.115pan.client_id '你的Client ID'")
        print("   openclaw config set skills.entries.115pan.client_secret '你的Client Secret'")
        print("")
        print("或设置环境变量：")
        print("   export ONEFIVEONE_CLIENT_ID='你的Client ID'")
        print("   export ONEFIVEONE_CLIENT_SECRET='你的Client Secret'")
        sys.exit(1)
    
    print(f"✅ 已配置 Client ID: {client_id[:20]}...")
    
    # 创建客户端并授权
    client = OAuth2Client(client_id, client_secret)
    
    if client.authorize():
        print("\n✅ 授权成功！Token 已保存。")
        print("现在可以使用其他命令了：")
        print("  ./115pan-search.sh 电影")
        print("  ./115pan-info.sh <file_id>")
    else:
        print("\n❌ 授权失败")
        sys.exit(1)

if __name__ == "__main__":
    main()
