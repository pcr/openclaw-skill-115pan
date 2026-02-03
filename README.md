---
name: 115pan
version: 1.0.0
description: 115 网盘资源搜索与管理。支持文件管理、云下载BT/磁力、上传下载。
metadata: {"openclaw":{"emoji":"📦","os":["darwin","linux"],"requires":{"bins":["python3"]},"primaryEnv":"ONEFIVEONE_CLIENT_ID"}}
---

# 115 网盘资源管理

115 网盘 OAuth2 API 完整支持，涵盖文件管理、云下载、上传等功能。

## 核心功能

| 类别 | 功能 |
|------|------|
| 🔐 **授权** | OAuth2 PKCE 手机扫码认证 |
| 🔍 **搜索** | 文件搜索、获取下载链接 |
| 📁 **管理** | 新建、复制、移动、重命名、删除 |
| ☁️ **云下载** | BT种子、磁力链接、任务管理 |
| ⬆️ **上传** | 文件上传、断点续传、秒传 |
| ♻️ **回收站** | 查看、还原、清理 |

## 配置

### 方式一：WebUI 配置
1. OpenClaw WebUI → Agent → Skills
2. 找到 **115pan** 输入 `client_id` / `client_secret`

### 方式二：命令行
```bash
openclaw config set skills.entries.115pan.client_id "你的Client ID"
openclaw config set skills.entries.115pan.client_secret "你的Client Secret"
openclaw gateway restart
```

## 文件管理命令

```bash
# 授权（首次使用）
./scripts/115pan-auth.sh

# 搜索文件
./scripts/115pan-search.sh "电影"
./scripts/115pan-search.sh "功夫" --get-links

# 文件详情
./scripts/115pan-info.sh <file_id>

# 新建文件夹
./scripts/115pan-mkdir.sh "电影" [--parent 0]

# 复制/移动
./scripts/115pan-copy.sh <file_id> <目标文件夹ID>
./scripts/115pan-move.sh <file_id> <目标文件夹ID>

# 重命名/删除
./scripts/115pan-rename.sh <file_id> "新名称"
./scripts/115pan-delete.sh <file_id>

# 回收站
./scripts/115pan-trash.sh           # 列表
./scripts/115pan-restore.sh <id>    # 还原
./scripts/115pan-trash-clean.sh     # 清空
```

## 云下载命令

```bash
# 任务管理
./scripts/115pan-cloud.sh list      # 任务列表
./scripts/115pan-cloud.sh quota     # 配额信息

# 添加下载
./scripts/115pan-cloud.sh add "magnet:链接"      # 磁力链接
./scripts/115pan-cloud.sh add "http://文件.url"  # HTTP链接
./scripts/115pan-cloud.sh bt "种子地址"          # BT种子

# 管理任务
./scripts/115pan-cloud.sh delete <任务ID>  # 删除
./scripts/115pan-cloud.sh clean            # 清空所有
```

## 文件上传命令

```bash
# 上传文件
./scripts/115pan-upload.sh upload "/path/to/file"

# 断点续传（支持大文件）
./scripts/115pan-upload.sh upload "/path/to/file" --resume

# 获取上传凭证（高级用法）
./scripts/115pan-upload.sh token           # 默认路径
./scripts/115pan-upload.sh token <文件夹ID> # 指定路径
```

## OAuth2 授权

```bash
./scripts/115pan-auth.sh
```

1. 显示二维码
2. 用 115 APP 扫码
3. 自动保存 Token

## 文件 ID 说明

- **根目录**: `0`
- **我的分享**: 搜索结果中显示
- **目标文件夹**: 复制/移动时需要

## 完整 API 列表

### 文件管理
| 功能 | API 端点 |
|------|----------|
| 文件列表 | GET /files |
| 文件详情 | GET /files/file_info |
| 文件搜索 | GET /files/search |
| 新建文件夹 | POST /files/create |
| 文件复制 | POST /files/copy |
| 文件移动 | POST /files/move |
| 文件重命名 | POST /files/update |
| 文件删除 | POST /files/delete |
| 下载链接 | GET /files/download |

### 云下载
| 功能 | API 端点 |
|------|----------|
| 任务列表 | GET /cloud/download/list |
| 配额信息 | GET /cloud/download/quota |
| 添加链接 | POST /cloud/download/add_url |
| 添加BT | POST /cloud/download/add_torrent |
| 解析种子 | POST /cloud/download/parse_torrent |
| 删除任务 | POST /cloud/download/delete |
| 清空任务 | POST /cloud/download/clean |

### 回收站
| 功能 | API 端点 |
|------|----------|
| 列表 | GET /trash |
| 还原 | POST /trash/restore |
| 清空 | POST /trash/clean |

### 文件上传
| 功能 | API 端点 |
|------|----------|
| 获取凭证 | GET /files/upload_token |
| 文件上传 | POST https://upload.115.com/upload.php |

## 申请开发者权限

1. 访问 https://115yun.com/open
2. 注册开发者，创建应用
3. 获取 `client_id` / `client_secret`
4. 回调地址：`http://127.0.0.1:18789/callback`
