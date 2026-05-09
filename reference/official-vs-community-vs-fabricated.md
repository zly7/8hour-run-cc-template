# 这套方案里 · 哪些是官方 / 哪些是社区惯例 / 哪些是经验编造

> 这一份对照表很重要——你拿这套模板去跟同事推荐、或者自己回头改的时候，应当知道**哪些动了风险更高**。

## 区分逻辑

- **✅ 官方**：Anthropic 文档、Claude Code 官方 release notes、Anthropic 工程博客明确写了的机制
- **⚠️ 社区惯例**：开发者社区里反复出现、有共识的模式，但官方没正式定义
- **❌ 作者编造（合理的猜测）**：原对话作者承认是自己编的，没有官方背书；用是没问题，但别当"参考实现"引用

## 对照表

| 元素 | 来源 | 备注 |
|---|---|---|
| Hook 系统 + 4 种类型（command/prompt/agent/http） | ✅ 官方 | `code.claude.com/docs/en/hooks` |
| `Stop` hook + `exit 2` + stderr 反馈协议 | ✅ 官方 | 同上 |
| `{"decision":"approve" \| "block","reason":...}` JSON 输出格式 | ✅ 官方 | prompt/agent 类型用 |
| `prompt` 类型 hook（用 Haiku 当裁判）支持 | ✅ 官方 | Claude Code v2.1+ |
| `agent` 类型 hook（subagent 用工具核查）支持 | ✅ 官方 | Claude Code v2.1+ |
| Anthropic 内部就用 LLM 评估 Stop hook | ✅ 官方 | 反编译 Claude Code 系统 prompt 看到内置的 "Hook condition evaluator (stop)" 145-token prompt（[Piebald-AI repo](https://github.com/Piebald-AI/claude-code-system-prompts)） |
| Initializer + Coding agent 双 prompt 模式 | ✅ 官方 | [Effective Harnesses](https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents) |
| `claude-progress.txt` 命名约定 | ✅ 官方 | 同上博客 + [autonomous-coding quickstart](https://github.com/anthropics/claude-quickstarts) |
| 用 Puppeteer MCP 做 e2e 验证（机制类似的真实 Anthropic 实践） | ✅ 官方 | 同上博客 |
| Plan mode（Shift+Tab 切换） | ✅ 官方 | Claude Code 内建 |
| `--dangerously-skip-permissions` 不允许写 `.claude/skills/`、`.claude/agents/`、`.claude/commands/` | ✅ 官方 | 最新版本起防 prompt injection 篡改 |
| `claude --remote` 云端执行 | ✅ 官方 | Pro/Max/Team/Enterprise 资格 |
| `/recap` 自动摘要 | ✅ 官方 | v2.1.108 引入 |
| Opus 4.7 默认 xhigh 推理强度 | ✅ 官方 | 4 月 23 日 postmortem 后默认 |
| Task budgets（API beta header `task-budgets-2026-03-13`） | ✅ 官方 | 让 agent 知道 token 预算节奏化工作 |
| Claude Managed Agents（API beta header `managed-agents-2026-04-01`，$0.08/小时） | ✅ 官方 | 4 月 8 日公测 |
| 3 层验证模式（语法 / 意图 / 回归） | ⚠️ 社区惯例 | 社区总结，Anthropic 博客提到核心思路但没用这个名字 |
| LangChain `PreCompletionChecklistMiddleware`（同等机制） | ⚠️ 社区惯例 | LangChain 那边的等价物 |
| Spotify Honk 系统用 verification loop 处理 ~50% PR 自动合并 | ⚠️ 社区案例 | 公开演讲提到过 |
| **`verify-feature-actually-done.sh` 这个具体文件名 + 脚本内容** | ❌ 作者编造 | 原对话作者明确承认是他自己写的示例，不是官方推荐 |
| `git diff feature-list.md` 里检测 `+- [x]` 的具体 grep 写法 | ❌ 作者编造 | 思路合理但没官方背书 |
| `STALL_LIMIT=3` 的具体阈值 | ❌ 作者编造 | 经验值，你可以按项目调 |
| `MAX_ITERATIONS=200` 的具体上限 | ❌ 作者编造 | 经验值 |
| feature ID 用 `F<phase>.<seq>` 格式 | ⚠️ 社区惯例 / ❌ 作者偏好 | 任何唯一 ID 都行 |
| `claude-progress.txt` 内的 4 段 schema（Current state / Completed / Failed / Open） | ❌ 作者编造 | 命名是作者的，但"专门记 failure 的段"是 Anthropic 博客强调的核心机制 |
| "Failed approaches 段强制写"这条原则 | ✅ 官方理念 | 博客原话："record failures so future sessions don't repeat them" |
| init.sh 必须打印 "ready" 这个具体约定 | ❌ 作者编造 | 你可以换成任何 sentinel；保持一致即可 |
| `ITER_SLEEP=5` 限速 | ❌ 作者编造 | 防 rate limit 的经验值 |

## 怎么用这张表

### 当你在改这套模板时

- 改 ✅ 官方那部分 → 慎重，可能违反协议（比如 hook 协议改了，hook 直接不响应）
- 改 ⚠️ 社区惯例 → 看自己习惯，没强约束
- 改 ❌ 作者编造 → 随便。`STALL_LIMIT`、`MAX_ITERATIONS`、文件名都可以按你的项目调

### 当你跟别人推荐这套模板时

引用 ✅ 那部分时可以放心说"官方支持"。
引用 ❌ 那部分时说"我们项目用了这个值，你按需调"，不要把作者的经验值当业界标准。

### 一个常见误区

> "我看你的 `verify-stop-command.sh` 写法，这是不是 Claude Code 推荐的标准 hook 脚本？"

不是。**hook 协议**是官方标准，**hook 脚本内容**是你自己写的。任何能在 stderr 输出错误 + `exit 2` 的脚本都符合协议；脚本里 grep 什么字段、跑什么命令，那是你自己的工程决策。

## 参考链接

- Claude Code hooks 文档：https://code.claude.com/docs/en/hooks
- Effective Harnesses for Long-Running Agents：https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents
- Autonomous coding quickstart：https://github.com/anthropics/claude-quickstarts
- Claude Code 系统 prompt 反编译：https://github.com/Piebald-AI/claude-code-system-prompts
- Self-Verification Loop 文章：https://dev.to/shipwithaiio/how-to-build-a-self-verification-loop-in-claude-code-3-layers-20-minutes-m1p
