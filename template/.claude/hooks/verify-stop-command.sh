#!/usr/bin/env bash
# verify-stop-command.sh — Stop hook · command 类型 · 确定性验证
#
# 触发时机：Claude 想结束当前 turn（即声称"做完了"）时。
# 工作：如果它给 feature-list.md 新加了 [x]，强制跑测试套件；测试不过 → exit 2 把错误反馈给 Claude，禁止它结束。
#
# 协议：
#   exit 0 → 放行
#   exit 2 + stderr 输出 → 阻止 Claude 结束，把 stderr 内容塞回它的 context 让它继续修
# 这是 Claude Code 官方 hook 协议（code.claude.com/docs/en/hooks）。
#
# 适用：CI 友好、可重复、不花 token、最便宜。
# 不适用：抓不出"unit 都过但语义跑偏"——那种情况换 prompt 或 agent 类型 hook。

set -uo pipefail

# 是否新加了 [x]？看暂存区的 feature-list.md diff
if git diff --cached feature-list.md 2>/dev/null | grep -q "^+- \[x\]"; then
  echo "[verify] feature 被标记完成。开始强制验证..." >&2

  # ─── 单元测试 ──────────────────────────────────────────
  if [ -f pytest.ini ] || [ -f pyproject.toml ] && grep -q "\[tool.pytest" pyproject.toml 2>/dev/null; then
    if ! python -m pytest -x --tb=short 2>&1 | tail -30 >&2; then
      echo "" >&2
      echo "VERIFICATION FAILED: 单元测试失败。不允许标记 feature 完成。" >&2
      echo "请回去修测试再提交，或者按 CLAUDE.md 的失败处理规则记录到 claude-progress.txt 后退出当轮。" >&2
      exit 2
    fi
  elif [ -f package.json ]; then
    if ! npm test --silent 2>&1 | tail -30 >&2; then
      echo "VERIFICATION FAILED: npm test 失败。" >&2
      exit 2
    fi
  elif [ -f go.mod ]; then
    if ! go test ./... 2>&1 | tail -30 >&2; then
      echo "VERIFICATION FAILED: go test 失败。" >&2
      exit 2
    fi
  fi

  # ─── e2e 测试（如果有 tests/e2e 目录） ──────────────────
  if [ -d tests/e2e ]; then
    if ! python -m pytest tests/e2e -x --tb=short 2>&1 | tail -30 >&2; then
      echo "VERIFICATION FAILED: e2e 测试失败。CLAUDE.md 明确要求 feature 完成必须 e2e 通过。" >&2
      exit 2
    fi
  fi

  # ─── 反作弊：检查没人新加 @skip ─────────────────────────
  if git diff --cached 2>/dev/null | grep -E "^\+.*(pytest\.mark\.skip|it\.skip|t\.Skip)" >&2; then
    echo "VERIFICATION FAILED: 检测到新加的 skip 标记。CLAUDE.md 禁止用 skip 让测试通过。" >&2
    exit 2
  fi

  echo "[verify] OK: 测试都过，feature 真完成。" >&2
fi

exit 0
