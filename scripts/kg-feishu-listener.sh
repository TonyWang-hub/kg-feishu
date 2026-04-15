#!/usr/bin/env bash
# kg-feishu-listener.sh — 飞书消息监听服务
# 由 install.sh 生成，由 launchctl 管理

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/../config.sh"

LOG="$HOME/.kg-feishu.log"
INGEST="$HOME/bin/kg-ingest.sh"

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" | tee -a "$LOG"; }

log "=== 飞书 kg 监听服务启动 ==="

"$LARK_BIN" event +subscribe \
  --as bot \
  --event-types im.message.receive_v1 | while IFS= read -r line; do

    [[ "$line" != "{"* ]] && continue

    content=$(echo "$line" | jq -r '.event.message.content | fromjson | .text // empty' 2>/dev/null || true)
    message_id=$(echo "$line" | jq -r '.event.message.message_id // empty' 2>/dev/null || true)

    content="${content#"${content%%[![:space:]]*}"}"
    content="${content%"${content##*[![:space:]]}"}"
    [[ -z "$content" ]] && continue

    if [[ "$content" == ${KG_PREFIX}* ]]; then
        input="${content#${KG_PREFIX}}"
        input="${input# }"

        if [[ "$input" == batch* ]]; then
            input="${input#batch}"; input="${input# }"
            log "批量模式: $input | reply_to=$message_id"
            bash "$INGEST" --reply-to "$message_id" batch $input 2>&1 | tee -a "$LOG" || log "批量处理失败"
        else
            log "单条模式: $input | reply_to=$message_id"
            bash "$INGEST" --reply-to "$message_id" "$input" 2>&1 | tee -a "$LOG" || log "单条处理失败"
        fi
    fi
done

log "=== 监听服务退出 ==="
