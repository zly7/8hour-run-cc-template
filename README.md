# 8 小时无人值守 · Claude Code 长跑元模板

> 这是一个**元模板（meta-template）+ 操作指南**。
> 它本身不是一个可直接 `bash run.sh` 的工程，而是一份"如何为你的新项目搭出一套通宵自动迭代系统"的拷贝-填空材料。
> 拿走 `template/` 里的文件、按 `GUIDE.md` 的四阶段顺序填充，就能让一个新项目也具备"睡 8 小时、Claude 给你自动推进 N 个 feature 并自验证"的能力。

---

## 它解决什么问题

让一段时间（典型是一晚 6–10 小时）变成可被机器利用的"工程产能"，而不是被 Claude 的"灵魂拷问"反复吵醒：

- 让 Claude 在凌晨 2 点不必猜你的判断 → **关键决策前置到阶段 0（你 + Claude Plan Mode）**。
- 让长会话不会被 auto-compaction 静默降智 → **每个迭代起一个全新 session**。
- 让 Claude 不能"自欺欺人地宣布完成" → **Stop hook 强制 e2e 验证才允许结束**。
- 让失败不被遗忘 → **`claude-progress.txt` 的 "Failed approaches" 段强制记录**。
- 让环境不漂移 → **每个 session 第一步就 `bash init.sh`**。
- 让卡住可以止损 → **runner 检测连续 N 次无 commit 就主动停**。

---

## 这套模板和别的方案有什么不一样

| 维度 | 常见 OpenSpec / spec-driven 方案 | 本套模板 |
|---|---|---|
| 状态持久化 | OpenSpec `tasks.md` 复选框 | `claude-progress.txt` + git log + `feature-list.md`（信息密度更高） |
| 失败学习 | 没有专门记录失败 | "Failed approaches" 强制段，新 session 不重蹈覆辙 |
| 环境一致性 | 每个 session 自己摸索 | `init.sh` 强制重建 |
| 防自欺欺人 | Claude 标完 [x] 就算完 | Stop hook（command + LLM-as-judge）双重把关 |
| 卡住检测 | 跑到 max iteration 才停 | 连续 N 次无 commit 就停 |
| 工具依赖 | 必须装 OpenSpec | 纯 bash + git + 标准 Claude Code |
| 云端友好 | 需 GitHub Action | 直接 `claude --remote` 跑 |

---

## 怎么开始（30 秒版）

```bash
# 1. 把元模板拷到你的新项目
cp -R 8hour-run-cc-template/template/. /path/to/your/new/project/

# 2. 进入新项目，按操作指南走四阶段
cd /path/to/your/new/project
open 8hour-run-cc-template/GUIDE.md
```

完整版请读 [GUIDE.md](GUIDE.md)。

---

## 目录结构

```
8hour-run-cc-template/
├── README.md                      ← 你正在读的这份
├── GUIDE.md                     ← 完整四阶段手册（必读）
│
├── template/                         ← 拷到你新项目里、按占位符填空的文件
│   ├── CLAUDE.md                  （阶段 0 产出：项目北极星）
│   ├── feature-list.md            （阶段 0 产出：任务清单）
│   ├── claude-progress.txt        （阶段 1 产出：进度文件初始格式）
│   ├── init.sh                    （阶段 1 产出：环境恢复脚本）
│   ├── scripts/
│   │   └── runner.sh              （阶段 2 用：主循环）
│   ├── prompts/
│   │   ├── plan-mode-guide.md       （阶段 0 用：跟 Claude 头脑风暴的引导词）
│   │   ├── initializer-agent.md   （阶段 1 用：第一次跑 runner 时的 prompt）
│   │   └── coding-agent.md        （阶段 2 用：每轮迭代 coding agent 的 prompt）
│   └── .claude/
│       ├── settings.json          （hook + 权限配置）
│       └── hooks/
│           ├── verify-stop-command.sh    （Stop hook · 跑测试 · 确定性）
│           ├── verify-stop-prompt.json   （Stop hook · LLM 单轮裁判 · 语义）
│           └── verify-stop-agent.json    （Stop hook · subagent 深度核查 · 最强）
│
└── reference/                           ← 速查资料、对照表，遇到问题查这里
    ├── four-phase-timeline.md
    ├── hook-types-comparison.md
    ├── three-layer-verification.md
    ├── official-vs-community-vs-fabricated.md
    ├── troubleshooting.md
    ├── pre-run-checklist.md
    ├── acceptance-checklist.md
    └── recent-updates.md
```

---

## 一句话总结

> **阶段 0 和阶段 3 是人在花钱（30–60 分钟），阶段 1 和阶段 2 是机器在花时间（6–10 小时无人）。**
> 这套模板的全部价值就是把这两类时间分清楚，让你的 8 小时睡眠真的产出代码，而不是变成一份你早上要重写一遍的废稿。
