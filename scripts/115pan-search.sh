#!/usr/bin/env python3
"""115 网盘文件搜索"""

import sys
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from 115pan_client import OAuth2Client, FilesAPI
from config import get_config
import requests

def format_size(size_bytes):
    """格式化文件大小"""
    for unit in ['B', 'KB', 'MB', 'GB', 'TB']:
        if size_bytes < 1024:
            return f"{size_bytes:.2f} {unit}"
        size_bytes /= 1024
    return f"{size_bytes:.2f} PB"

def main():
    keyword = sys.argv[1] if len(sys.argv) > 1 else ""
    get_links = "--get-links" in sys.argv or "-l" in sys.argv
    
    if not keyword:
        print("用法: ./115pan-search.sh <关键词> [--get-links]")
        print("示例:")
        print("       ./115pan-search.sh 功夫 -l")
        sys.exit(1)
    
    print(f"\n🔍 搜索: {keyword}")
    print("═" * 60)
    
    # 获取配置
    client_id, client_secret = get_config()
    
    if not client_id or not client_secret:
        print("⚠️  未配置客户端凭证！")
        print("请先执行授权：")
        print("  ./115pan-auth.sh")
        sys.exit(1)
    
    # 搜索文件
    client = OAuth2Client(client_id, client_secret)
    api = FilesAPI(client)
    
    result = api.search(keyword)
    
    if not result or result.get("state") != True:
        print("❌ 搜索失败")
        sys.exit(1)
    
    files = result.get("data", [])
    if not files:
        print("📭 未找到相关文件")
        sys.exit(0)
    
    print(f"📦 找到 {len(files)} 个结果\n")
    
    for i, f in enumerate(files[:30], 1):  # 最多显示30个
        file_id = str(f.get("file_id", ""))
        name = f.get("file_name", "未知")
        size = f.get("size", 0)
        is_folder = f.get("is_folder", 0)
        path = f.get("path", "/")
        
        file_type = "📁 文件夹" if is_folder else "📄 文件"
        
        print(f"{i:2}. {file_type} {name}")
        print(f"    ID: {file_id}")
        print(f"    大小: {format_size(size)}")
        print(f"    路径: {path}")
        
        if get_links and file_id and not is_folder:
            download = api.download(file_id)
            if download and download.get("url"):
                print(f"    🔗 下载: {download['url'][:80]}...")
        
        print()
    
    if len(files) > 30:
        print(f"... 还有 {len(files) - 30} 个结果未显示")
    
    print("═" * 60)
    print(f"✅ 搜索完成，共 {len(files)} 个文件")

if __name__ == "__main__":
    main()
