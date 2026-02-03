#!/usr/bin/env python3
# 115 网盘下载链接获取
# 用法: ./115pan-download.sh <file_id>

import sys
import os
import requests
import urllib.parse

COOKIE = os.environ.get("ONEFIVEONE_COOKIE", "")
API_BASE = "https://webapi.115.com"
HEADERS = {
    "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36",
    "Accept": "application/json, text/plain, */*",
    "Accept-Language": "zh-CN,zh;q=0.9,en;q=0.8",
    "Origin": "https://115.com",
    "Referer": "https://115.com/",
}

def get_cookie_dict():
    if not COOKIE:
        return {}
    return {k.strip(): v.strip() for k, v in COOKIE.split(";") if "=" in k}

def get_download_link(file_id):
    """获取下载链接"""
    url = f"{API_BASE}/files/download"
    params = {"file_id": file_id}
    
    try:
        resp = requests.get(url, params=params, cookies=get_cookie_dict(), headers=HEADERS, timeout=30)
        data = resp.json()
        print(f"响应: {data}")
        
        if data.get("state") and data.get("url"):
            return data["url"]
        return None
    except Exception as e:
        print(f"错误: {e}")
        return None

def get_file_info(file_id):
    """获取文件信息"""
    url = f"{API_BASE}/files/file_info"
    params = {"file_id": file_id, "format": "json"}
    
    try:
        resp = requests.get(url, params=params, cookies=get_cookie_dict(), headers=HEADERS, timeout=30)
        data = resp.json()
        if data.get("state"):
            return data
        return None
    except:
        return None

def format_size(size_bytes):
    for unit in ['B', 'KB', 'MB', 'GB', 'TB']:
        if size_bytes < 1024:
            return f"{size_bytes:.2f} {unit}"
        size_bytes /= 1024
    return f"{size_bytes:.2f} PB"

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("用法: ./115pan-download.sh <file_id>")
        print("示例: ./115pan-download.sh 123456789")
        sys.exit(1)
    
    file_id = sys.argv[1]
    
    print(f"\n📦 获取下载链接: {file_id}")
    print("═" * 60)
    
    if not COOKIE:
        print("⚠️  未配置 Cookie！")
        print("请设置 ONEFIVEONE_COOKIE 环境变量")
        sys.exit(1)
    
    # 获取文件信息
    info = get_file_info(file_id)
    if info:
        print(f"📁 文件名: {info.get('file_name', '未知')}")
        print(f"📊 大小: {format_size(info.get('size', 0))}")
        print(f"📂 路径: {info.get('path', '/')}")
        print()
    
    # 获取下载链接
    download_url = get_download_link(file_id)
    
    if download_url:
        print(f"✅ 下载链接:")
        print(f"\n{download_url}\n")
        print("⚠️  链接有效期约 24 小时")
        print("💡 使用 qBittorrent 或下载工具打开链接")
    else:
        print("❌ 无法获取下载链接")
        print("可能原因:")
        print("  1. Cookie 已过期")
        print("  2. 文件不存在或无权访问")
        print("  3. API 限制")
    
    print("═" * 60)
