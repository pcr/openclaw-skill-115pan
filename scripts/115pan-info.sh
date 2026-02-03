#!/usr/bin/env python3
"""115 网盘文件详情"""

import sys
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from 115pan_client import OAuth2Client, FilesAPI
from config import get_config

def format_size(size_bytes):
    for unit in ['B', 'KB', 'MB', 'GB', 'TB']:
        if size_bytes < 1024:
            return f"{size_bytes:.2f} {unit}"
        size_bytes /= 1024
    return f"{size_bytes:.2f} PB"

def main():
    file_id = sys.argv[1] if len(sys.argv) > 1 else ""
    
    if not file_id:
        print("用法: ./115pan-info.sh <file_id>")
        print("示例: ./115pan-info.sh 1234567890")
        sys.exit(1)
    
    print(f"\n📄 文件详情: {file_id}")
    print("═" * 60)
    
    client_id, client_secret = get_config()
    if not client_id or not client_secret:
        print("⚠️  未配置客户端凭证！")
        sys.exit(1)
    
    client = OAuth2Client(client_id, client_secret)
    api = FilesAPI(client)
    
    # 获取文件信息
    info = api.info(file_id)
    
    if not info or info.get("state") != True:
        print("❌ 获取失败")
        sys.exit(1)
    
    f = info
    name = f.get("file_name", "未知")
    size = f.get("size", 0)
    is_folder = f.get("is_folder", 0)
    path = f.get("path", "/")
    created = f.get("create_time", "")
    modified = f.get("file_time", "")
    
    file_type = "📁 文件夹" if is_folder else "📄 文件"
    
    print(f"名称: {name}")
    print(f"类型: {file_type}")
    print(f"ID: {file_id}")
    print(f"大小: {format_size(size)}")
    print(f"路径: {path}")
    print(f"创建: {created}")
    print(f"修改: {modified}")
    print()
    
    # 获取下载链接
    if not is_folder:
        download = api.download(file_id)
        if download and download.get("url"):
            print(f"🔗 下载链接:")
            print(f"\n{download['url']}\n")
            print("⚠️  链接有效期约 24 小时")
        else:
            print("⚠️  无法获取下载链接")
    
    print("═" * 60)

if __name__ == "__main__":
    main()
