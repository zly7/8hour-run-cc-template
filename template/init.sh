#!/usr/bin/env bash
# init.sh — 每个 Claude session 启动时跑一次的环境恢复脚本。
#
# 设计要求（不要破坏）：
#   1. **幂等**——重复跑结果一致。
#   2. **快**——理想 < 30 秒，因为每轮迭代都跑。
#   3. **静默 OK，不静默失败**——成功就少输出，失败要 exit 非 0。
#   4. **末尾打印 "ready"**——initializer / coding agent 的 prompt 会校验这一点。
#
# 如何按你的项目改：把下面 <PYTHON> / <NODE> / <GO> 三个分支挑一个保留、
# 改成你真实的栈，其它分支删掉。也可以三个都留作"polyglot 项目"。

set -euo pipefail
cd "$(dirname "$0")"

# ─── Python 项目示例 ────────────────────────────────────────────
# if [ ! -d .venv ]; then
#   python3.12 -m venv .venv
# fi
# # shellcheck disable=SC1091
# source .venv/bin/activate
# pip install -q -e ".[dev]" 2>/dev/null || \
#   pip install -q fastapi uvicorn sqlalchemy alembic httpx pytest pytest-cov passlib pyjwt
# if [ ! -f dev.db ]; then
#   alembic upgrade head 2>/dev/null || true
# fi
# python -c "from <YOUR_APP_MODULE>.main import app; print('app imports ok')" 2>&1 \
#   || echo "WARN: app import failed (may be expected on first run before F1.1)"

# ─── Node / TypeScript 项目示例 ─────────────────────────────────
# if [ ! -d node_modules ]; then
#   npm ci --silent || npm install --silent
# fi
# # 类型检查作为冒烟
# npx tsc --noEmit 2>&1 | head -5 || echo "WARN: tsc errors (may be expected on first run)"

# ─── Go 项目示例 ───────────────────────────────────────────────
# go mod download
# go build ./... 2>&1 | head -5 || echo "WARN: build errors (may be expected on first run)"

# ─── 通用：确保关键工具可用 ─────────────────────────────────────
command -v git >/dev/null || { echo "ERR: git not found"; exit 1; }

echo "ready"
