# 四阶段时间线 · 谁在什么时候做什么

```
阶段 0：规划（20–60 分钟，有人参与）
─────────────────────────────────────────────
角色：你 + Claude（plan mode，只读不写）
工具：Claude Code 交互 + Shift+Tab 切到 plan mode
产出：CLAUDE.md + feature-list.md（commit 入库）
能否跳过？❌ 永远不能。哪怕 feature list 只有 3 行写白板上。
─────────────────────────────────────────────


阶段 1：初始化（5–10 分钟，基本无人）
─────────────────────────────────────────────
角色：runner.sh 第一次跑 → 调用 initializer agent
触发：检测到 claude-progress.txt 不存在
产出：init.sh（如需补全）+ claude-progress.txt + scaffold commit
要求：bash init.sh 退码 0 + 打印 "ready"
能否跳过？✅ 可以——你也可以手写 init.sh + claude-progress.txt
         然后让 runner 直接进阶段 2。
─────────────────────────────────────────────


阶段 2：执行（6–10 小时，无人）
─────────────────────────────────────────────
角色：runner.sh 主循环 + 每轮一个全新的 coding agent session
机制：每轮 Claude
       1. bash init.sh 恢复环境
       2. 读 claude-progress.txt + git log
       3. 找 feature-list.md 第一条 [ ]
       4. TDD 实现 + 全套测试 + e2e
       5. 通过则 [x] + 追加 progress + commit；不过则记 Failed approaches
runner 监控：
       - 连续 STALL_LIMIT (默认 3) 轮无 commit → 写 STALLED.txt 停
       - 所有 feature [x] → 停
       - 达到 MAX_ITERATIONS → 停
能否跳过？❌ 这是核心环节。
─────────────────────────────────────────────


阶段 3：验收（早上，20–40 分钟，有人）
─────────────────────────────────────────────
角色：你
工具：git log + 测试套件 + 进度文件 + STALLED.txt（如有）
产出：决策 = 接受 / 修补 / 重启某些 feature
要写回的：把这次踩到的坑回填到新项目的 CLAUDE.md（不是这个元模板）
能否跳过？✅ 可以，但你会失去"经验沉淀"——下一晚还会撞同一面墙。
─────────────────────────────────────────────
```

## 时间在哪里花掉

| 阶段 | 你的耗时 | 机器耗时 | 主要花在 |
|---|---|---|---|
| 0 | 30–60 min | 0 | 思考、争论、改 feature 列表 |
| 1 | 0 | 5–10 min | initializer 搭脚手架 |
| 2 | 0 | 6–10 hr | runner 跑 N 轮迭代 |
| 3 | 20–40 min | 0 | review、修小问题、决策 |
| 总计 | **约 1 小时** | **约 8 小时** | — |

> 这套架构的全部价值就是把人和机器的时间彻底分开。
> 你 1 小时的高质量参与，换机器 8 小时的产能——前提是阶段 0 的质量过关。

## 每个阶段的产物如何被下一阶段消费

```
[阶段 0]
  CLAUDE.md ─────────┐
  feature-list.md ─┐ │
                   │ │
              ↓    ↓ ↓
[阶段 1]      ┌──────────────┐
              │ initializer  │
              └──────┬───────┘
                     │ 读 CLAUDE.md + feature-list.md
                     │ 写 init.sh + claude-progress.txt
                     │ 初始 commit
                     ↓
[阶段 2 · 第 1 轮]
              ┌──────────────┐
              │ coding agent │ ← 读 progress + git log + feature-list.md
              └──────┬───────┘    跑 init.sh
                     │            实现一个 feature
                     │            ↓
                     │ 追加 progress + 新 commit
                     ↓
[阶段 2 · 第 2 轮（全新 session）]
              ┌──────────────┐
              │ coding agent │ ← 读上一轮追加后的 progress
              └──────┬───────┘   ...
                     ↓
              （重复 N 次直到完成或 stall）
                     │
                     ↓
[阶段 3]      你 = 读 git log + progress + 跑测试 + 决策
```

**关键：阶段 2 的每一轮 coding agent 都是全新 session**，没有上一轮的 in-memory context。这就是为什么 progress file 必须信息密度高、为什么 Failed approaches 段必须强制写——它是跨 session 的唯一记忆。
