# 最近更新摘要 · 2026 年 4–5 月对长跑场景有用的特性

> 这份按"时间倒序 / 与长跑相关性"排。基线请保证 `claude --version` ≥ **2.1.116**。

## 一、模型与质量

### Opus 4.7 默认 xhigh effort
- 4 月 23 日 postmortem 之后，`claude-opus-4-7` 默认就是 xhigh 推理强度
- 长跑任务质量回到（甚至高于）之前水平
- runner.sh 显式带：`--model claude-opus-4-7`（已在元模板里）

### 2.1.116（4 月 20 日）修了三个降智 bug
- 早于这版的 client，长 session context 处理有 bug，长跑场景容易出"看似在工作其实在偷懒"
- **必须先 `claude --version` 确认**

## 二、Hook 系统

### 4 种 hook 类型支持稳定
- `command` / `prompt` / `agent` / `http` & `mcp_tool`
- `prompt` 和 `agent` 是 LLM-as-judge 的官方支持，比社区时代的"command 包 LLM 调用"清爽得多
- 详见 [hook-types-comparison.md](hook-types-comparison.md)

### `--dangerously-skip-permissions` 不再允许写 `.claude/skills/` 等目录
- 即便 prompt injection 也很难篡改 agent 配置
- 长跑场景里：用 bypass 模式（`--permission-mode bypassPermissions` 或 `--dangerously-skip-permissions`）相对安全了，配合精细的 `permissions.deny`（bypass 下唯一硬护栏）一起用。本元模板默认就是 bypass。

## 三、长跑相关的新特性

### `/recap` 自动摘要（v2.1.108）
- 半路离开回来 `/recap` 会出"发生了什么"
- 长跑里可让 coding agent 在 commit 前主动生成 recap，写到 progress file 的 Completed features 段
- 元模板没默认启用，可选

### Task budgets（API beta）
- API beta header：`task-budgets-2026-03-13`
- 让 agent 知道自己还有多少 token 预算，主动节奏化工作
- **如果你用 SDK 而不是 CLI**，对 8 小时任务有用
- CLI 暂时透传不便，先放着

### Claude Managed Agents（公测）
- API beta header：`managed-agents-2026-04-01`
- 4 月 8 日开测、$0.08/小时
- 你只给目标，他们托管整个 agent loop（沙箱 / 状态持久化 / 错误恢复）
- 适合不想运维 harness 的场景——本元模板的另一种选择
- 资格：要 API access；具体启动方式见 Anthropic 文档

## 四、云端模式

### `claude --remote` 已稳定
- 把代码 push 到 GitHub，本地一行命令启动云端 agent
- 关电脑、回家睡觉，所有计算在 Anthropic VM 里
- 资格：Pro/Max/Team/Enterprise
- 长跑场景里**比本地通宵更省心**——本机不需要 caffeinate、不会被你白天误关、不占电

```bash
git push origin main
claude --remote "Read CLAUDE.md and feature-list.md. \
  Run scripts/runner.sh with MAX_ITERATIONS=200. \
  When done, summarize and open a PR."
```

进度从手机 `/tasks` 看。

## 五、和元模板搭配的推荐组合

### 入门套餐（保守）
- Claude Code 2.1.116+
- 本地运行 + caffeinate
- Stop hook：`command` 类型（`verify-stop-command.sh`）
- 模型：`claude-opus-4-7`

### 进阶套餐（高完成度）
- Claude Code 最新稳定版
- 本地运行 + caffeinate
- Stop hook：`command` + `prompt` 双层串联（3 层验证模式）
- 模型：`claude-opus-4-7`，effort 默认

### 重武器套餐（高质量、高敏感任务）
- Claude Code 最新稳定版
- `claude --remote` 云端
- Stop hook：`agent` 类型
- 模型：`claude-opus-4-7`

### 完全托管套餐（不想运维）
- Claude Managed Agents（beta）
- 不需要本地 runner / 不需要 init.sh
- 你只交付：CLAUDE.md + feature-list.md
- 用 SDK 启动，详见 Anthropic 文档

## 六、值得关注的官方资源

- **Effective Harnesses for Long-Running Agents**（Anthropic 工程博客）
  - https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents
  - 本元模板的设计源头，重点章节："Failed approaches"、"Initializer + Coding agent"、"Verify, don't trust"

- **Autonomous Coding Quickstart**（Anthropic 官方仓库）
  - https://github.com/anthropics/claude-quickstarts
  - 真实可跑的最小例子，跟本模板的设计一致

- **Hooks 文档**
  - https://code.claude.com/docs/en/hooks

- **Claude Code 系统 prompt 反编译**（社区）
  - https://github.com/Piebald-AI/claude-code-system-prompts
  - 看 Claude Code 内部怎么用 LLM 评估 hook，加深理解

## 七、本元模板的更新策略建议

- **季度一次**回头跟 Anthropic 的最新博客对一次：本模板的设计是否仍是"官方推荐"
- **每次跑过一晚**：把那次踩的坑回填到对应项目的 CLAUDE.md（不是这份元模板）
- **每次本元模板被复用 ≥ 5 次**：把跨项目都遇到的坑回填到 [troubleshooting.md](troubleshooting.md)

> 元模板的价值，不是"完美一次写就"，而是"每次复用都能轻量演进"。
