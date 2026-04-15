#!/usr/bin/env bash
# ============================================================
# kg-feishu 一键安装脚本
# 用法: bash install.sh
# 前置条件:
#   1. 已安装 claude CLI（claude --version 能运行）
#   2. 已安装 lark-cli 并完成 `lark-cli auth login`
#   3. 已安装 jq（brew install jq）
#   4. 已复制 config.example.sh 为 config.sh 并填写配置
# ============================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CONFIG="$SCRIPT_DIR/config.sh"

# ── 颜色输出 ────────────────────────────────────────────────
GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'
info()    { echo -e "${GREEN}[✓]${NC} $*"; }
warn()    { echo -e "${YELLOW}[!]${NC} $*"; }
error()   { echo -e "${RED}[✗]${NC} $*"; exit 1; }
section() { echo -e "\n${YELLOW}── $* ──${NC}"; }

# ── 检查配置文件 ─────────────────────────────────────────────
section "检查配置"
[[ -f "$CONFIG" ]] || error "请先复制 config.example.sh 为 config.sh 并填写配置"
source "$CONFIG"

[[ -d "$VAULT_DIR" ]]       || error "VAULT_DIR 不存在: $VAULT_DIR"
[[ -f "$CLAUDE_BIN" ]]      || error "CLAUDE_BIN 不存在: $CLAUDE_BIN"
command -v "$LARK_BIN" &>/dev/null || error "lark-cli 未找到: $LARK_BIN"
command -v jq &>/dev/null   || error "jq 未安装，请运行: brew install jq"
info "配置检查通过"

# ── 安装脚本到 ~/bin ─────────────────────────────────────────
section "安装脚本"
mkdir -p "$HOME/bin"

# 生成 kg-ingest.sh（注入 config 路径）
sed "s|source \"\$SCRIPT_DIR/../config.sh\"|source \"$CONFIG\"|g" \
    "$SCRIPT_DIR/scripts/kg-ingest.sh" > "$HOME/bin/kg-ingest.sh"
chmod +x "$HOME/bin/kg-ingest.sh"
info "已安装 ~/bin/kg-ingest.sh"

# 生成 kg-feishu-listener.sh（注入 config 路径）
sed "s|source \"\$SCRIPT_DIR/../config.sh\"|source \"$CONFIG\"|g" \
    "$SCRIPT_DIR/scripts/kg-feishu-listener.sh" > "$HOME/bin/kg-feishu-listener.sh"
chmod +x "$HOME/bin/kg-feishu-listener.sh"
info "已安装 ~/bin/kg-feishu-listener.sh"

# ── 安装 Claude Code 命令到 Vault ───────────────────────────
section "安装 Claude Code 命令"
COMMANDS_DIR="$VAULT_DIR/.claude/commands"
mkdir -p "$COMMANDS_DIR"
cp "$SCRIPT_DIR/commands/"*.md "$COMMANDS_DIR/"
info "已安装命令到 $COMMANDS_DIR"

# ── 更新全局 CLAUDE.md ────────────────────────────────────────
section "配置全局知识库索引"
GLOBAL_CLAUDE="$HOME/.claude/CLAUDE.md"
if ! grep -q "个人知识库" "$GLOBAL_CLAUDE" 2>/dev/null; then
    cat >> "$GLOBAL_CLAUDE" <<EOF

## 个人知识库

路径：$VAULT_DIR
涉及 AI Agent、工程实践、Claude Code、创业研究等领域时，读取该目录 CLAUDE.md 获取导航，按需读取具体笔记。

召回命令：/recall <主题>
EOF
    info "已更新 ~/.claude/CLAUDE.md"
else
    warn "~/.claude/CLAUDE.md 已有知识库配置，跳过"
fi

# ── 安装 launchctl 服务 ──────────────────────────────────────
section "安装后台服务"
PLIST_LABEL="com.$(whoami).kg-feishu"
PLIST_PATH="$HOME/Library/LaunchAgents/$PLIST_LABEL.plist"

# 提取 PATH（保留关键路径）
INSTALL_PATH="$(dirname "$CLAUDE_BIN"):$(dirname "$LARK_BIN"):/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"

cat > "$PLIST_PATH" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$PLIST_LABEL</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>$HOME/bin/kg-feishu-listener.sh</string>
    </array>
    <key>EnvironmentVariables</key>
    <dict>
        <key>PATH</key>
        <string>$INSTALL_PATH</string>
        <key>HOME</key>
        <string>$HOME</string>
        <key>USER</key>
        <string>$(whoami)</string>
        <key>TMPDIR</key>
        <string>/tmp</string>
    </dict>
    <key>KeepAlive</key>
    <true/>
    <key>RunAtLoad</key>
    <true/>
    <key>StandardOutPath</key>
    <string>$HOME/.kg-feishu.log</string>
    <key>StandardErrorPath</key>
    <string>$HOME/.kg-feishu-error.log</string>
    <key>ThrottleInterval</key>
    <integer>10</integer>
</dict>
</plist>
EOF
info "已生成 $PLIST_PATH"

# 卸载旧服务（如有）
launchctl unload "$PLIST_PATH" 2>/dev/null || true
# 加载新服务
launchctl load "$PLIST_PATH"
sleep 2

PID=$(launchctl list | grep "$PLIST_LABEL" | awk '{print $1}')
if [[ "$PID" =~ ^[0-9]+$ ]]; then
    info "服务已启动，PID=$PID"
else
    warn "服务启动异常，运行 'tail -20 ~/.kg-feishu-error.log' 查看错误"
fi

# ── 完成 ─────────────────────────────────────────────────────
echo ""
echo -e "${GREEN}============================================${NC}"
echo -e "${GREEN}  kg-feishu 安装完成！${NC}"
echo -e "${GREEN}============================================${NC}"
echo ""
echo "使用方式（飞书发消息给 Bot）："
echo "  ${KG_PREFIX} https://example.com/article"
echo "  ${KG_PREFIX} batch https://url1.com"
echo "                    https://url2.com"
echo ""
echo "日志位置："
echo "  tail -f ~/.kg-feishu.log"
echo ""
