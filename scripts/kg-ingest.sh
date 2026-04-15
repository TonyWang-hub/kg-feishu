#!/usr/bin/env bash
# kg-ingest.sh — 知识库摄入入口
# 由 install.sh 生成

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/../config.sh"

LOG="$HOME/.kg-ingest.log"
log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" | tee -a "$LOG"; }

# 解析 --reply-to 参数
REPLY_TO=""
if [[ "${1:-}" == "--reply-to" ]]; then
    REPLY_TO="$2"; shift 2
fi

[[ $# -eq 0 ]] && { echo "用法: kg-ingest.sh [--reply-to <msg_id>] <url或内容>"; exit 1; }

MODE="single"
if [[ "$1" == "batch" ]]; then MODE="batch"; shift; fi

reply_feishu() {
    [[ -n "$REPLY_TO" ]] && "$LARK_BIN" im +messages-reply \
        --message-id "$REPLY_TO" --text "$1" --as bot 2>/dev/null || true
}

cd "$VAULT_DIR"
log "=== 开始摄入 MODE=$MODE: $* ==="
reply_feishu "⏳ 正在摄入，请稍候..."

# 设置代理（如配置了的话）
if [[ -n "${CLAUDE_PROXY:-}" ]]; then
    export HTTPS_PROXY="$CLAUDE_PROXY"
    export ALL_PROXY="$CLAUDE_PROXY"
fi
export CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=true
export DISABLE_TELEMETRY=true
export DISABLE_AUTOUPDATER=true

if [[ "$MODE" == "batch" ]]; then
    OUTPUT=$("$CLAUDE_BIN" --dangerously-skip-permissions \
        --add-dir "$VAULT_DIR" -p "/ingest-batch $*" 2>&1)
else
    OUTPUT=$("$CLAUDE_BIN" --dangerously-skip-permissions \
        --add-dir "$VAULT_DIR" -p "/ingest $*" 2>&1)
fi

echo "$OUTPUT" | tee -a "$LOG"
log "=== 摄入完成 ==="

SUMMARY=$(echo "$OUTPUT" | grep -v "^Warning\|^Failed\|^\[" | tail -15 | head -10)
reply_feishu "✅ 摄入完成

$SUMMARY"
