#!/usr/bin/env python3
"""
115 网盘 OAuth2 API 客户端
支持 PKCE 授权模式
"""

import os
import sys
import json
import time
import uuid
import hashlib
import base64
import webbrowser
import requests
from urllib.parse import urlencode, urlparse, parse_qs
from http.server import HTTPServer, BaseHTTPRequestHandler
from threading import Thread
import threading

# 配置
API_BASE = "https://openapi.115.com"
AUTH_URL = "https:// passport.115.com/oauth2/authorize"
TOKEN_URL = "https://openapi.115.com/oauth2/token"

# Token 文件
TOKEN_FILE = os.path.expanduser("~/.config/115pan/tokens.json")

class TokenManager:
    """Token 管理器"""
    
    def __init__(self):
        self.token_file = TOKEN_FILE
        os.makedirs(os.path.dirname(self.token_file), exist_ok=True)
        self.tokens = self.load_tokens()
    
    def load_tokens(self):
        """加载 Token"""
        if os.path.exists(self.token_file):
            try:
                with open(self.token_file, 'r') as f:
                    return json.load(f)
            except:
                pass
        return {}
    
    def save_tokens(self, tokens):
        """保存 Token"""
        self.tokens = tokens
        with open(self.token_file, 'w') as f:
            json.dump(tokens, f, indent=2)
    
    def get(self, key):
        return self.tokens.get(key)
    
    def set(self, key, value):
        self.tokens[key] = value
        self.save_tokens(self.tokens)
    
    def is_valid(self):
        """检查 Token 是否有效"""
        access_token = self.tokens.get("access_token")
        expires_at = self.tokens.get("expires_at", 0)
        return access_token and time.time() < expires_at

class OAuth2Client:
    """115 OAuth2 客户端"""
    
    def __init__(self, client_id, client_secret):
        self.client_id = client_id
        self.client_secret = client_secret
        self.token_manager = TokenManager()
        self.code_verifier = None
        self.code_challenge = None
        self.state = None
        self.server = None
        self.authorize_result = {}
    
    def generate_pkce(self):
        """生成 PKCE 参数"""
        # code_verifier: 随机字符串
        self.code_verifier = base64.urlsafe_b64encode(
            uuid.uuid4().bytes + uuid.uuid4().bytes
        ).decode().rstrip('=')
        
        # code_challenge: code_verifier 的 SHA256 hash
        digest = hashlib.sha256(self.code_verifier.encode()).digest()
        self.code_challenge = base64.urlsafe_b64encode(digest).decode().rstrip('=')
        
        # state: 防止 CSRF
        self.state = base64.urlsafe_b64encode(uuid.uuid4().bytes).decode().rstrip('=')
        
        return self.code_verifier, self.code_challenge, self.state
    
    def get_authorization_url(self):
        """获取授权 URL"""
        code_verifier, code_challenge, state = self.generate_pkce()
        
        params = {
            "client_id": self.client_id,
            "redirect_uri": "http://127.0.0.1:18789/callback",
            "response_type": "code",
            "code_challenge": code_challenge,
            "code_challenge_method": "S256",
            "state": state,
            "scope": "basic file_label offline",
        }
        
        return f"{AUTH_URL}?{urlencode(params)}", code_verifier
    
    def start_callback_server(self):
        """启动回调服务器"""
        class CallbackHandler(BaseHTTPRequestHandler):
            client = None
            
            def do_GET(self):
                # 发送 200 响应
                self.send_response(200)
                self.send_header('Content-type', 'text/html; charset=utf-8')
                self.end_headers()
                
                # 解析回调参数
                parsed = urlparse(self.path)
                params = parse_qs(parsed.query)
                
                # 存储结果
                CallbackHandler.client.authorize_result = {
                    "code": params.get("code", [None])[0],
                    "state": params.get("state", [None])[0],
                    "error": params.get("error", [None])[0],
                }
                
                # 显示成功页面
                success_html = """<!DOCTYPE html>
<html>
<head><title>授权成功</title></head>
<body style="font-family: Arial; text-align: center; padding: 50px;">
<h1 style="color: #4CAF50;">授权成功！</h1>
<p>请返回终端继续...</p>
</body></html>"""
                self.wfile.write(success_html.encode('utf-8'))
                
                # 关闭服务器
                threading.Thread(target=self.server.shutdown).start()
        
        CallbackHandler.client = self
        
        self.server = HTTPServer(('127.0.0.1', 18789), CallbackHandler)
        return self.server
    
    def authorize(self):
        """开始授权流程"""
        print("\n📱 115 网盘授权")
        print("═" * 50)
        
        # 检查是否已有有效 Token
        if self.token_manager.is_valid():
            print("✅ Token 有效，无需重新授权")
            return True
        
        # 获取授权 URL
        auth_url, code_verifier = self.get_authorization_url()
        
        print(f"\n🔗 正在打开授权页面...")
        print(f"📱 请用 115 APP 扫码授权\n")
        print(f"授权 URL: {auth_url}\n")
        
        # 打开浏览器
        webbrowser.open(auth_url)
        
        # 启动回调服务器
        print("⏳ 等待授权...")
        self.start_callback_server()
        self.server.serve_forever()
        
        # 检查结果
        result = self.authorize_result
        if result.get("error"):
            print(f"❌ 授权失败: {result['error']}")
            return False
        
        if not result.get("code"):
            print("❌ 未收到授权码")
            return False
        
        # 交换 Token
        print("🔄 正在获取 Token...")
        if self.exchange_token(result["code"], code_verifier):
            print("✅ 授权成功！")
            return True
        else:
            print("❌ 获取 Token 失败")
            return False
    
    def exchange_token(self, code, code_verifier):
        """交换授权码获取 Token"""
        data = {
            "client_id": self.client_id,
            "client_secret": self.client_secret,
            "code": code,
            "code_verifier": code_verifier,
            "grant_type": "authorization_code",
            "redirect_uri": "http://127.0.0.1:18789/callback",
        }
        
        try:
            resp = requests.post(TOKEN_URL, data=data, timeout=30)
            resp.raise_for_status()
            tokens = resp.json()
            
            if tokens.get("access_token"):
                # 计算过期时间
                tokens["expires_at"] = time.time() + tokens.get("expires_in", 7200)
                self.token_manager.save_tokens(tokens)
                return True
            
            print(f"❌ 获取 Token 失败: {tokens}")
            return False
            
        except Exception as e:
            print(f"❌ 请求失败: {e}")
            return False
    
    def refresh_token(self):
        """刷新 Token"""
        refresh_token = self.token_manager.get("refresh_token")
        if not refresh_token:
            return False
        
        data = {
            "client_id": self.client_id,
            "client_secret": self.client_secret,
            "refresh_token": refresh_token,
            "grant_type": "refresh_token",
        }
        
        try:
            resp = requests.post(TOKEN_URL, data=data, timeout=30)
            resp.raise_for_status()
            tokens = resp.json()
            
            if tokens.get("access_token"):
                tokens["expires_at"] = time.time() + tokens.get("expires_in", 7200)
                self.token_manager.save_tokens(tokens)
                return True
            
            return False
            
        except:
            return False
    
    def ensure_token(self):
        """确保 Token 有效"""
        if not self.token_manager.is_valid():
            if not self.refresh_token():
                return False
        return True
    
    def get_headers(self):
        """获取请求头"""
        return {
            "Authorization": f"Bearer {self.token_manager.get('access_token')}",
            "User-Agent": "115/2.0.0",
            "Content-Type": "application/json",
        }


# ==================== API 客户端 ====================

class FilesAPI:
    """文件 API"""
    
    def __init__(self, client):
        self.client = client
    
    def list(self, parent_id="0", page=1, size=100):
        """获取文件列表"""
        if not self.client.ensure_token():
            return None
        
        params = {
            "user_id": self.client.token_manager.get("user_id"),
            "cid": parent_id,
            "page": page,
            "size": size,
            "format": "json",
            "fc_mix": "1",
        }
        
        try:
            resp = requests.get(
                f"{API_BASE}/files",
                params=params,
                headers=self.client.get_headers(),
                timeout=30
            )
            resp.raise_for_status()
            return resp.json()
        except Exception as e:
            print(f"❌ 获取文件列表失败: {e}")
            return None
    
    def search(self, keyword, page=1, size=50):
        """搜索文件"""
        if not self.client.ensure_token():
            return None
        
        params = {
            "search_value": keyword,
            "page": page,
            "size": size,
            "format": "json",
        }
        
        try:
            resp = requests.get(
                f"{API_BASE}/files/search",
                params=params,
                headers=self.client.get_headers(),
                timeout=30
            )
            resp.raise_for_status()
            return resp.json()
        except Exception as e:
            print(f"❌ 搜索失败: {e}")
            return None
    
    def info(self, file_id):
        """获取文件详情"""
        if not self.client.ensure_token():
            return None
        
        params = {"file_id": file_id, "format": "json"}
        
        try:
            resp = requests.get(
                f"{API_BASE}/files/file_info",
                params=params,
                headers=self.client.get_headers(),
                timeout=30
            )
            resp.raise_for_status()
            return resp.json()
        except Exception as e:
            print(f"❌ 获取文件详情失败: {e}")
            return None
    
    def download(self, file_id):
        """获取下载链接"""
        if not self.client.ensure_token():
            return None
        
        params = {"file_id": file_id}
        
        try:
            resp = requests.get(
                f"{API_BASE}/files/download",
                params=params,
                headers=self.client.get_headers(),
                timeout=30
            )
            resp.raise_for_status()
            return resp.json()
        except Exception as e:
            print(f"❌ 获取下载链接失败: {e}")
            return None
    
    def create(self, pid, name, is_file=0):
        """新建文件夹"""
        if not self.client.ensure_token():
            return None
        
        data = {
            "pid": pid,
            "name": name,
            "is_file": str(is_file),  # 0=文件夹, 1=文件
        }
        
        try:
            resp = requests.post(
                f"{API_BASE}/files/create",
                data=data,
                headers=self.client.get_headers(),
                timeout=30
            )
            resp.raise_for_status()
            return resp.json()
        except Exception as e:
            print(f"❌ 创建失败: {e}")
            return None
    
    def copy(self, file_id, pid):
        """复制文件"""
        if not self.client.ensure_token():
            return None
        
        data = {"file_id": file_id, "pid": pid}
        
        try:
            resp = requests.post(
                f"{API_BASE}/files/copy",
                data=data,
                headers=self.client.get_headers(),
                timeout=30
            )
            resp.raise_for_status()
            return resp.json()
        except Exception as e:
            print(f"❌ 复制失败: {e}")
            return None
    
    def move(self, file_id, pid):
        """移动文件"""
        if not self.client.ensure_token():
            return None
        
        data = {"file_id": file_id, "pid": pid}
        
        try:
            resp = requests.post(
                f"{API_BASE}/files/move",
                data=data,
                headers=self.client.get_headers(),
                timeout=30
            )
            resp.raise_for_status()
            return resp.json()
        except Exception as e:
            print(f"❌ 移动失败: {e}")
            return None
    
    def rename(self, file_id, name):
        """重命名"""
        if not self.client.ensure_token():
            return None
        
        data = {"file_id": file_id, "file_name": name}
        
        try:
            resp = requests.post(
                f"{API_BASE}/files/update",
                data=data,
                headers=self.client.get_headers(),
                timeout=30
            )
            resp.raise_for_status()
            return resp.json()
        except Exception as e:
            print(f"❌ 重命名失败: {e}")
            return None
    
    def delete(self, file_id):
        """删除文件"""
        if not self.client.ensure_token():
            return None
        
        data = {"file_id": file_id}
        
        try:
            resp = requests.post(
                f"{API_BASE}/files/delete",
                data=data,
                headers=self.client.get_headers(),
                timeout=30
            )
            resp.raise_for_status()
            return resp.json()
        except Exception as e:
            print(f"❌ 删除失败: {e}")
            return None


class TrashAPI:
    """回收站 API"""
    
    def __init__(self, client):
        self.client = client
    
    def list(self, page=1, size=100):
        """获取回收站列表"""
        if not self.client.ensure_token():
            return None
        
        params = {"page": page, "size": size, "format": "json"}
        
        try:
            resp = requests.get(
                f"{API_BASE}/trash",
                params=params,
                headers=self.client.get_headers(),
                timeout=30
            )
            resp.raise_for_status()
            return resp.json()
        except Exception as e:
            print(f"❌ 获取回收站失败: {e}")
            return None
    
    def restore(self, file_id):
        """还原文件"""
        if not self.client.ensure_token():
            return None
        
        data = {"file_id": file_id}
        
        try:
            resp = requests.post(
                f"{API_BASE}/trash/restore",
                data=data,
                headers=self.client.get_headers(),
                timeout=30
            )
            resp.raise_for_status()
            return resp.json()
        except Exception as e:
            print(f"❌ 还原失败: {e}")
            return None
    
    def clean(self):
        """清空回收站"""
        if not self.client.ensure_token():
            return None
        
        try:
            resp = requests.post(
                f"{API_BASE}/trash/clean",
                headers=self.client.get_headers(),
                timeout=30
            )
            resp.raise_for_status()
            return resp.json()
        except Exception as e:
            print(f"❌ 清空失败: {e}")
            return None


# ==================== 便捷函数 ====================

def get_client():
    """获取 API 客户端"""
    from config import get_config
    client_id, client_secret = get_config()
    if not client_id or not client_secret:
        print("❌ 未配置 client_id 和 client_secret")
        print("请先配置:")
        print("  openclaw config set skills.entries.115pan.client_id '你的Client ID'")
        print("  openclaw config set skills.entries.115pan.client_secret '你的Client Secret'")
        sys.exit(1)
    
    return OAuth2Client(client_id, client_secret)


if __name__ == "__main__":
    print("115 API 客户端模块")
