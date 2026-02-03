#!/usr/bin/env python3
"""115 网盘文件上传 API"""

import sys
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from 115pan_client import OAuth2Client
from config import get_config
import requests
import hashlib

API_BASE = "https://openapi.115.com"

class UploadAPI:
    """文件上传 API"""
    
    def __init__(self, client):
        self.client = client
        self.headers = self.client.get_headers()
    
    def get_token(self, target_path_id="0"):
        """获取上传凭证"""
        params = {"path_id": target_path_id}
        
        try:
            resp = requests.get(
                f"{API_BASE}/files/upload_token",
                params=params,
                headers=self.client.get_headers(),
                timeout=30
            )
            resp.raise_for_status()
            return resp.json()
        except Exception as e:
            print(f"❌ 获取上传凭证失败: {e}")
            return None
    
    def upload_file(self, file_path, target_path_id="0"):
        """上传文件"""
        if not os.path.exists(file_path):
            print(f"❌ 文件不存在: {file_path}")
            return None
        
        # 获取上传凭证
        token_result = self.get_token(target_path_id)
        if not token_result or not token_result.get("token"):
            print("❌ 无法获取上传凭证")
            return None
        
        token = token_result["token"]
        
        # 计算文件 SHA1
        print("📐 计算文件 SHA1...")
        sha1 = self.calc_sha1(file_path)
        
        # 上传文件
        file_name = os.path.basename(file_path)
        file_size = os.path.getsize(file_path)
        
        print(f"📤 上传文件: {file_name} ({self.format_size(file_size)})")
        
        with open(file_path, 'rb') as f:
            files = {"file": (file_name, f)}
            data = {
                "token": token,
                "SHA1": sha1,
                "file_id": target_path_id,
            }
            
            try:
                resp = requests.post(
                    "https://upload.115.com/upload.php",
                    files=files,
                    data=data,
                    timeout=3600  # 大文件可能需要更长时间
                )
                resp.raise_for_status()
                result = resp.json()
                
                if result.get("state"):
                    print("✅ 上传成功！")
                    return result
                else:
                    print(f"❌ 上传失败: {result}")
                    return None
                    
            except Exception as e:
                print(f"❌ 上传失败: {e}")
                return None
    
    def upload_resume(self, file_path, target_path_id="0"):
        """断点续传（检查文件是否已存在）"""
        if not os.path.exists(file_path):
            print(f"❌ 文件不存在: {file_path}")
            return None
        
        file_name = os.path.basename(file_path)
        file_size = os.path.getsize(file_path)
        sha1 = self.calc_sha1(file_path)
        
        print(f"📤 断点续传: {file_name}")
        print(f"   大小: {self.format_size(file_size)}")
        print(f"   SHA1: {sha1}")
        
        # 获取上传凭证
        token_result = self.get_token(target_path_id)
        if not token_result:
            return None
        
        # 检查是否秒传
        if token_result.get("need_upload") == 0:
            print("✅ 秒传成功！文件已存在")
            return {"state": True, "file_id": token_result.get("file_id")}
        
        # 需要上传
        token = token_result["token"]
        return self._do_upload(file_path, token)
    
    def _do_upload(self, file_path, token):
        """执行上传"""
        file_name = os.path.basename(file_path)
        
        with open(file_path, 'rb') as f:
            files = {"file": (file_name, f)}
            data = {"token": token}
            
            try:
                resp = requests.post(
                    "https://upload.115.com/upload.php",
                    files=files,
                    data=data,
                    timeout=3600
                )
                resp.raise_for_status()
                result = resp.json()
                
                if result.get("state"):
                    print("✅ 上传成功！")
                else:
                    print(f"❌ 上传失败: {result}")
                
                return result
                
            except Exception as e:
                print(f"❌ 上传失败: {e}")
                return None
    
    def calc_sha1(self, file_path):
        """计算文件 SHA1"""
        sha1 = hashlib.sha1()
        with open(file_path, 'rb') as f:
            while True:
                data = f.read(8192)
                if not data:
                    break
                sha1.update(data)
        return sha1.hexdigest()
    
    def format_size(self, size_bytes):
        for unit in ['B', 'KB', 'MB', 'GB', 'TB']:
            if size_bytes < 1024:
                return f"{size_bytes:.2f} {unit}"
            size_bytes /= 1024
        return f"{size_bytes:.2f} PB"


def cmd_upload(file_path, target_id="0", resume=False):
    """上传文件"""
    if not os.path.exists(file_path):
        print(f"❌ 文件不存在: {file_path}")
        return
    
    print(f"\n📤 上传文件")
    print("═" * 60)
    
    client_id, client_secret = get_config()
    client = OAuth2Client(client_id, client_secret)
    api = UploadAPI(client)
    
    if resume:
        api.upload_resume(file_path, target_id)
    else:
        api.upload_file(file_path, target_id)
    
    print("═" * 60)


def cmd_get_token(path_id="0"):
    """获取上传凭证"""
    print(f"\n🔑 获取上传凭证")
    print("═" * 60)
    
    client_id, client_secret = get_config()
    client = OAuth2Client(client_id, client_secret)
    api = UploadAPI(client)
    
    result = api.get_token(path_id)
    
    if result:
        print(f"Token: {result.get('token', 'N/A')[:50]}...")
        print(f"需要上传: {result.get('need_upload', 'N/A')}")
        if result.get('file_id'):
            print(f"文件ID: {result.get('file_id')}")
    else:
        print("❌ 获取失败")
    
    print("═" * 60)


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    
    if cmd == "token" and len(sys.argv) > 2:
        cmd_get_token(sys.argv[2])
    elif cmd == "token":
        cmd_get_token()
    elif cmd == "upload" and len(sys.argv) > 2:
        resume = "--resume" in sys.argv
        cmd_upload(sys.argv[2], resume=resume)
    elif cmd == "upload":
        print("用法:")
        print("  ./115pan-upload.sh upload <文件路径>")
        print("  ./115pan-upload.sh upload <文件路径> --resume")
        print("  ./115pan-upload.sh token              # 获取凭证")
    else:
        print("用法:")
        print("  ./115pan-upload.sh upload <文件路径>")
        print("  ./115pan-upload.sh upload <文件路径> --resume")
        print("  ./115pan-upload.sh token              # 获取凭证")
