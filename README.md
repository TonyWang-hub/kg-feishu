# kg-feishu — 飞书驱动的知识库自动摄入工具

在飞书给 Bot 发一条消息，Claude Code 自动抓取内容、整理成结构化笔记、存入 Obsidian 知识库并推送 GitHub。

## 效果

```
你发：/kg https://example.com/article
Bot：⏳ 正在摄入，请稍候...
Bot：✅ 摄入完成
     新增笔记：资料/学习笔记/2026-04/xx-文章标题.md
     核心内容：...
```

## 前置条件

| 工具 | 安装方式 | 验证 |
|------|---------|------|
| Claude Code CLI | 官网下载 | `claude --version` |
| lark-cli | `brew install lark-cli` 或官方文档 | `lark-cli --version` |
| jq | `brew install jq` | `jq --version` |
| 飞书自建应用 Bot | 飞书开放平台创建，开启消息事件权限 | — |

**lark-cli 配置：**
```bash
lark-cli auth login   # 按提示完成飞书授权
```

## 安装步骤

```bash
# 1. 复制配置文件
cp config.example.sh config.sh

# 2. 编辑配置（填写 vault 路径、claude 路径等）
vim config.sh

# 3. 一键安装
bash install.sh
```

## 配置说明

| 配置项 | 说明 | 示例 |
|--------|------|------|
| `VAULT_DIR` | Obsidian vault 路径 | `~/Documents/my-kb` |
| `CLAUDE_BIN` | claude CLI 路径 | `/usr/local/bin/claude` |
| `LARK_BIN` | lark-cli 路径 | `/usr/local/bin/lark-cli` |
| `KG_PREFIX` | 飞书触发前缀 | `/kg` |
| `CLAUDE_PROXY` | Claude 认证代理（可选） | `http://127.0.0.1:3213` |

> `CLAUDE_PROXY`：如果 claude 在后台服务中报 403 认证失败，填写本地代理地址。通常是 Claude Code 配套的认证代理服务。

## 使用方式

在飞书给 Bot 发消息：

```
# 摄入单篇文章
/kg https://example.com/article

# 摄入纯文本内容
/kg 今天学到了 xxx 概念，核心是...

# 批量摄入多个 URL
/kg batch https://url1.com
          https://url2.com
```

## 文件说明

```
kg-feishu/
├── install.sh                  # 一键安装脚本
├── config.example.sh           # 配置模板（复制为 config.sh 填写）
├── scripts/
│   ├── kg-feishu-listener.sh   # 飞书 WebSocket 监听服务
│   └── kg-ingest.sh            # 摄入入口（调 claude + 回复飞书）
├── commands/                   # Claude Code Skill 命令
│   ├── ingest.md               # /ingest 单条摄入
│   ├── ingest-batch.md         # /ingest-batch 批量摄入
│   ├── connect.md              # /connect 建立笔记关联
│   └── wiki-update.md          # /wiki-update 每周维护
└── README.md
```

## 日志与排查

```bash
# 查看运行日志
tail -f ~/.kg-feishu.log

# 查看服务错误
tail -f ~/.kg-feishu-error.log

# 查看服务状态
launchctl list | grep kg-feishu

# 重启服务
launchctl unload ~/Library/LaunchAgents/com.$(whoami).kg-feishu.plist
launchctl load   ~/Library/LaunchAgents/com.$(whoami).kg-feishu.plist
```

## 架构

```
飞书消息 /kg <url>
    ↓
kg-feishu-listener.sh（WebSocket 常驻）
    ↓
kg-ingest.sh
    ├── 回复「⏳ 处理中」
    ├── 调用 claude --dangerously-skip-permissions -p "/ingest <url>"
    │       ↓
    │   抓取 URL → 分类 → 生成笔记 → 更新索引 → git push
    └── 回复「✅ 摄入完成 + 摘要」
```
