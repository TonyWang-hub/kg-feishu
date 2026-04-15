#!/usr/bin/env bash
# ============================================================
# kg-feishu 配置文件
# 复制此文件为 config.sh，填写你的配置后运行 install.sh
# ============================================================

# 知识库 Vault 路径（Obsidian 仓库根目录）
VAULT_DIR="$HOME/Documents/your-knowledge-base"

# Claude Code CLI 路径（运行 `which claude` 获取）
CLAUDE_BIN="/usr/local/bin/claude"

# lark-cli 路径（运行 `which lark-cli` 获取）
LARK_BIN="/usr/local/bin/lark-cli"

# 飞书触发前缀（发消息时以此开头触发摄入）
KG_PREFIX="/kg"

# Claude 认证代理（可选）
# 如果 claude 在后台服务中报 403 认证失败，填写代理地址
# 不需要则留空
CLAUDE_PROXY=""
# 示例：CLAUDE_PROXY="http://127.0.0.1:3213"
