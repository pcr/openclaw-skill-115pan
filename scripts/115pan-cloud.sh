#!/usr/bin/env python3
"""115 网盘云下载任务管理"""

import sys
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from 115pan_client import OAuth2Client
from config import get_config
import requests

API_BASE = "https://openapi.115.com"

class CloudAPI:
    def __init__(self, client):
        self.client = client
        self.headers = self.client.get_headers()
        self.headers["Content-Type"] = "application/x-www-form-urlencoded"
    
    def list(self, page=1, size=50):
        params = {"page": page, "size": size}
        resp = requests.get(f"{API_BASE}/cloud/download/list", params=params, headers=self.client.get_headers(), timeout=30)
        resp.raise_for_status()
        return resp.json()
    
    def quota(self):
        resp = requests.get(f"{API_BASE}/cloud/download/quota", headers=self.client.get_headers(), timeout=30)
        resp.raise_for_status()
        return resp.json()
    
    def add_url(self, url, path_id="0"):
        return requests.post(f"{API_BASE}/cloud/download/add_url", data={"url": url, "path_id": path_id}, headers=self.headers, timeout=30).json()
    
    def add_torrent(self, torrent_url, path_id="0"):
        return requests.post(f"{API_BASE}/cloud/download/add_torrent", data={"torrent_url": torrent_url, "path_id": path_id}, headers=self.headers, timeout=30).json()
    
    def parse_torrent(self, torrent_url):
        return requests.post(f"{API_BASE}/cloud/download/parse_torrent", data={"torrent_url": torrent_url}, headers=self.headers, timeout=30).json()
    
    def delete(self, task_id):
        return requests.post(f"{API_BASE}/cloud/download/delete", data={"task_id": task_id}, headers=self.headers, timeout=30).json()
    
    def clean(self):
        return requests.post(f"{API_BASE}/cloud/download/clean", headers=self.headers, timeout=30).json()


def format_size(b):
    for u in ['B', 'KB', 'MB', 'GB', 'TB']:
        if b < 1024:
            return f"{b:.2f} {u}"
        b /= 1024
    return f"{b:.2f} PB"


def list_tasks():
    client_id, client_secret = get_config()
    client = OAuth2Client(client_id, client_secret)
    api = CloudAPI(client)
    
    print("\n📥 云下载任务")
    print("═" * 60)
    
    result = api.list()
    if result.get("state") != True:
        print("❌ 获取失败")
        return
    
    tasks = result.get("data", [])
    if not tasks:
        print("📭 无任务")
        return
    
    status_map = {0: "等待", 1: "下载中", 2: "完成", 3: "失败", 4: "暂停"}
    
    for i, t in enumerate(tasks, 1):
        print(f"{i}. {t.get('file_name', '未知')}")
        print(f"   ID: {t.get('task_id')} | 大小: {format_size(t.get('file_size', 0))}")
        print(f"   状态: {status_map.get(t.get('status'), t.get('status'))} {t.get('percent', 0)}%")
        print()
    
    print("═" * 60)


def show_quota():
    client_id, client_secret = get_config()
    client = OAuth2Client(client_id, client_secret)
    api = CloudAPI(client)
    
    print("\n📊 云下载配额")
    print("═" * 60)
    
    result = api.quota()
    if result.get("state"):
        print(f"总空间: {format_size(result.get('total', 0))}")
        print(f"已使用: {format_size(result.get('used', 0))}")
    else:
        print("❌ 获取失败")
    
    print("═" * 60)


def add_download(url, path_id="0"):
    print(f"\n🔗 添加下载: {url}")
    print("═" * 60)
    
    client_id, client_secret = get_config()
    client = OAuth2Client(client_id, client_secret)
    api = CloudAPI(client)
    
    result = api.add_url(url, path_id)
    if result.get("state"):
        print(f"✅ 已添加，任务ID: {result.get('task_id')}")
    else:
        print(f"❌ 失败: {result}")
    
    print("═" * 60)


def add_bt(torrent_url, path_id="0"):
    print(f"\n🌱 添加BT: {torrent_url}")
    print("═" * 60)
    
    client_id, client_secret = get_config()
    client = OAuth2Client(client_id, client_secret)
    api = CloudAPI(client)
    
    # 解析种子
    print("📖 解析种子...")
    parse_result = api.parse_torrent(torrent_url)
    if parse_result.get("state"):
        files = parse_result.get("files", [])
        print(f"包含 {len(files)} 个文件")
        for f in files[:3]:
            print(f"  - {f.get('name')} ({format_size(f.get('size', 0))})")
        if len(files) > 3:
            print(f"  ... 等共 {len(files)} 个")
    
    # 添加任务
    print("\n📥 添加任务...")
    result = api.add_torrent(torrent_url, path_id)
    if result.get("state"):
        print(f"✅ 已添加，任务ID: {result.get('task_id')}")
    else:
        print(f"❌ 失败: {result}")
    
    print("═" * 60)


def delete_task(task_id):
    print(f"\n🗑️ 删除任务: {task_id}")
    print("═" * 60)
    
    client_id, client_secret = get_config()
    client = OAuth2Client(client_id, client_secret)
    api = CloudAPI(client)
    
    result = api.delete(task_id)
    if result.get("state"):
        print("✅ 已删除")
    else:
        print(f"❌ 失败: {result}")
    
    print("═" * 60)


def clean_all():
    print("\n🧹 清空所有任务")
    print("═" * 60)
    
    confirm = input("确认清空? (输入 y): ")
    if confirm.lower() != 'y':
        print("已取消")
        return
    
    client_id, client_secret = get_config()
    client = OAuth2Client(client_id, client_secret)
    api = CloudAPI(client)
    
    result = api.clean()
    if result.get("state"):
        print("✅ 已清空")
    else:
        print(f"❌ 失败: {result}")
    
    print("═" * 60)


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "list"
    
    if cmd == "list":
        list_tasks()
    elif cmd == "quota":
        show_quota()
    elif cmd == "add" and len(sys.argv) > 2:
        add_download(sys.argv[2])
    elif cmd == "bt" and len(sys.argv) > 2:
        add_bt(sys.argv[2])
    elif cmd == "delete" and len(sys.argv) > 2:
        delete_task(sys.argv[2])
    elif cmd == "clean":
        clean_all()
    else:
        print("""
115 云下载管理

用法:
  ./115pan-cloud.sh list           # 任务列表
  ./115pan-cloud.sh quota          # 配额信息
  ./115pan-cloud.sh add <url>      # 添加链接下载
  ./115pan-cloud.sh bt <torrent>   # 添加BT下载
  ./115pan-cloud.sh delete <id>    # 删除任务
  ./115pan-cloud.sh clean          # 清空所有
""")
