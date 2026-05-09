#!/usr/bin/env bash
# runner.sh — 主循环。把它放在你新项目根目录的 scripts/ 下。
#
# 调用方式：
#   ./scripts/runner.sh                       # 默认 100 次迭代
#   MAX_ITERATIONS=5 ./scripts/runner.sh      # 白天冒烟用
#   MAX_ITERATIONS=200 ./scripts/runner.sh    # 通宵
#
# 环境变量：
#   MAX_ITERATIONS   最大迭代次数（默认 100）
#   STALL_LIMIT      连续多少次无 commit 就停（默认 3）
#   ITER_SLEEP       两轮之间的限速秒数（默认 5）
#   CLAUDE_MODEL     模型（默认 claude-opus-4-7）
#   PROMPTS_DIR      prompt 文件目录（默认 ./prompts）

set -euo pipefail

PROJECT_ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$PROJECT_ROOT"

PROGRESS=claude-progress.txt
FEATURES=feature-list.md
MAX_ITERATIONS=${MAX_ITERATIONS:-100}
STALL_LIMIT=${STALL_LIMIT:-3}
ITER_SLEEP=${ITER_SLEEP:-5}
CLAUDE_MODEL=${CLAUDE_MODEL:-claude-opus-4-7}
PROMPTS_DIR=${PROMPTS_DIR:-prompts}
LOG_DIR="logs/$(date +%Y%m%d-%H%M%S)"
mkdir -p "$LOG_DIR"

echo "[runner] starting · MAX_ITERATIONS=$MAX_ITERATIONS · STALL_LIMIT=$STALL_LIMIT · model=$CLAUDE_MODEL"
echo "[runner] logs in $LOG_DIR"

# ────────────────────────────────────────────────────────────────
# 工具函数
# ────────────────────────────────────────────────────────────────

extract_initializer_prompt() {
  # 从 prompts/initializer-agent.md 里抽取 ``` 围栏内的 prompt 正文
  awk '/^```$/{f=1-f; next} f' "$PROMPTS_DIR/initializer-agent.md"
}

extract_coding_prompt() {
  awk '/^```$/{f=1-f; next} f' "$PROMPTS_DIR/coding-agent.md"
}

# ────────────────────────────────────────────────────────────────
# Step 0: Initializer（仅第一次跑）
# ────────────────────────────────────────────────────────────────

if [ ! -f "$PROGRESS" ]; then
  echo "[runner] First run detected (no $PROGRESS). Invoking initializer..."

  INIT_PROMPT=$(extract_initializer_prompt)
  if [ -z "$INIT_PROMPT" ]; then
    echo "[runner] FATAL: cannot extract initializer prompt from $PROMPTS_DIR/initializer-agent.md"
    exit 1
  fi

  echo "$INIT_PROMPT" | claude -p --bare \
    --permission-mode bypassPermissions \
    --model "$CLAUDE_MODEL" \
    --allowedTools "Read,Write,Edit,Bash,Glob,Grep" \
    > "$LOG_DIR/init.log" 2>&1 || true

  if [ ! -f "$PROGRESS" ]; then
    echo "[runner] FATAL: initializer did not create $PROGRESS. See $LOG_DIR/init.log"
    exit 1
  fi

  echo "[runner] Initializer done. Progress file:"
  cat "$PROGRESS"
fi

# ────────────────────────────────────────────────────────────────
# Step 1: 主循环
# ────────────────────────────────────────────────────────────────

ITER=0
NO_PROGRESS_COUNT=0
LAST_COMMIT=$(git rev-parse HEAD)

while [ $ITER -lt "$MAX_ITERATIONS" ]; do
  ITER=$((ITER + 1))
  echo ""
  echo "═══ Iteration $ITER / $MAX_ITERATIONS ═══"

  # 全部完成 → 退出
  REMAINING=$(grep -c "^- \[ \]" "$FEATURES" 2>/dev/null || echo 0)
  if [ "$REMAINING" -eq 0 ]; then
    echo "[runner] All features complete!"
    break
  fi

  NEXT=$(grep "^- \[ \]" "$FEATURES" | head -1)
  echo "[runner] Next feature: $NEXT"
  echo "[runner] Remaining: $REMAINING"

  CODING_PROMPT=$(extract_coding_prompt | sed "s/\$ITER/$ITER/g")

  # 每轮起一个全新 session（关键：不用 --continue） 这里使用 ｜ 来组装这个提示词，自动能够选到 md 里面的内容
  # bypassPermissions：跳过所有"是否允许"的二次确认，hook 和 permissions.deny 仍生效
  echo "$CODING_PROMPT" | claude -p --bare \
    --permission-mode bypassPermissions \
    --model "$CLAUDE_MODEL" \
    --allowedTools "Read,Write,Edit,Bash,Glob,Grep" \
    --output-format json \
    > "$LOG_DIR/iter-$ITER.log" 2>&1 || true

  # ─── 检测进度 ────────────────────────────────────────────
  CURRENT_COMMIT=$(git rev-parse HEAD)
  if [ "$CURRENT_COMMIT" = "$LAST_COMMIT" ]; then
    NO_PROGRESS_COUNT=$((NO_PROGRESS_COUNT + 1))
    echo "[runner] WARN: no new commit ($NO_PROGRESS_COUNT consecutive)"
  else
    NO_PROGRESS_COUNT=0
    LAST_COMMIT=$CURRENT_COMMIT
    echo "[runner] OK: new commit $CURRENT_COMMIT"
  fi

  if [ $NO_PROGRESS_COUNT -ge "$STALL_LIMIT" ]; then
    echo "[runner] STALLED after $STALL_LIMIT iterations without progress. Stopping."
    cat > STALLED.txt <<EOF
Stalled at iteration $ITER.
Last commit: $LAST_COMMIT
Next intended feature: $NEXT
Logs: $LOG_DIR
Action: read $PROGRESS "Failed approaches" section, decide whether to split the feature, change approach, or intervene manually.
EOF
    break
  fi

  sleep "$ITER_SLEEP"
done

# ────────────────────────────────────────────────────────────────
# Step 2: 总结
# ────────────────────────────────────────────────────────────────

DONE=$(grep -c "^- \[x\]" "$FEATURES" 2>/dev/null || echo 0)
TOTAL=$(grep -c "^- \[" "$FEATURES" 2>/dev/null || echo 0)
echo ""
echo "═══ Run complete ═══"
echo "Features completed: $DONE / $TOTAL"
echo "Iterations used:    $ITER"
echo "Logs:               $LOG_DIR"
[ -f STALLED.txt ] && echo "⚠ Stalled — see STALLED.txt"
