# 3 层验证模式 · 为什么只跑测试不够

社区里最系统的总结来自 dev.to 上的 "How to build a self-verification loop in Claude Code"。下面是模式本身：

## 为什么 1 层（只跑测试）会漏

只在 Stop hook 跑 `pytest -x`，可以抓出：

- ❌ 语法错误
- ❌ 测试不通过
- ❌ 类型错误（如果用 mypy/tsc）

抓不出：

- ❌ "用户说的是 pagination，Claude 加了 sorting"——所有测试照样通过，因为没人写过分页测试
- ❌ "Claude 把那条标红的测试 `@pytest.mark.skip` 了"——剩下的测试都过
- ❌ "Claude 把测试里的 `assert response.status_code == 200` 改成了 `assert response.status_code in (200, 500)`"——测试通过，但行为完全不对

## 3 层模式

```
        ┌─────────────────────────────┐
        │  第 1 层：语法层               │  ← PostToolUse + command
        │  每次 Edit 后跑                │     lint / tsc / ruff
        │  抓：拼写错、类型错             │     秒级反馈
        └─────────────────────────────┘
                       ↓
        ┌─────────────────────────────┐
        │  第 2 层：意图层               │  ← Stop + prompt（LLM 裁判）
        │  Claude 想结束时跑            │     Haiku 单轮 prompt
        │  抓："功能对不对"              │     秒级，几十 token
        └─────────────────────────────┘
                       ↓
        ┌─────────────────────────────┐
        │  第 3 层：回归层               │  ← Stop + command
        │  Claude 想结束时跑            │     pytest / npm test / go test
        │  抓："旧的有没有破"            │     测试套件耗时
        └─────────────────────────────┘
```

每一层有自己擅长的失败模式。

## 三层各自擅长什么

| 层 | 擅长 | 不擅长 |
|---|---|---|
| 语法层 | 拼写、类型、import 错、语法错 | 语义、回归 |
| 意图层 | "用户要的是 X，它做的是 Y" | 不能跑代码所以抓不出 runtime bug |
| 回归层 | 旧功能有没有破 | 新功能本身对不对 |

## 三层叠加的具体配置

settings.json 大致长这样：

```json
{
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Edit",
        "hooks": [
          { "type": "command", "command": "ruff check --fix . 2>&1 | tail -5", "timeout": 10 }
        ]
      }
    ],
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": ".claude/hooks/verify-stop-command.sh",
            "timeout": 180
          },
          {
            "type": "prompt",
            "prompt": "Review the assistant's final message. Did it complete what the user asked, or something adjacent?\n\nUser request context (most recent in session): $ARGUMENTS\n\nReturn JSON only: {\"decision\":\"approve\"} OR {\"decision\":\"block\",\"reason\":\"<gap>\"}",
            "timeout": 30
          }
        ]
      }
    ]
  }
}
```

> **顺序很重要**：command 在前、prompt 在后。command 抓得到的（测试都不过）就不浪费 token 找 Haiku；command 通过了再让 Haiku 看意图。

## "LLM-as-judge" 在长跑里有多有效

社区数据点：

- Anthropic 自己的 [Effective Harnesses 文章](https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents) 报告"换 harness 不换模型，benchmark 提升 13.7 个百分点"
- LangChain 把这个模式做成了 `PreCompletionChecklistMiddleware`
- Spotify 的 Honk 系统用类似 verification loop，~50% 的 PR 自动合并

> 翻成长跑场景：100 个 feature 的项目，一晚跑完。1 层验证可能你早上拿到 70 个真完成 + 20 个假完成；3 层验证可能拿到 80 个真完成 + 10 个被 hook 挡下要求继续修。后者你的早上验收时间从 2 小时变成 30 分钟。

## 反作弊补丁

LLM-as-judge 也会被骗。比如 Claude 知道有 prompt hook 看意图，于是在 final message 里胡编："已实现分页，包含 ?page= 和 ?limit= 参数"——而代码里根本没有。

应对方法：升级到 agent 类型（参考 [hook-types-comparison.md](hook-types-comparison.md)）。subagent 会真去 grep 代码看 `page` 关键字、Bash 真请求一下 endpoint，胡编无所遁形。

## 一个实战例子

任务：F3.3 加学生搜索。

**Claude 干的事**：写了 `/students` 端点的 `?search=` 参数，但忘了改 service 层 query，端点收到参数但 SQL 没用。

**1 层（只跑测试）的结果**：所有现有测试通过（搜索测试还没人写）→ 标 [x] → 早上你才发现搜索不工作。

**2 层（加意图）的结果**：意图层 Haiku 看 final message 说"已实现搜索"，但看不到代码 → 也放行。

**3 层（加 reviewer subagent）的结果**：subagent 去 grep `search` 关键字 → 发现 service 层根本没改 → block，reason: "endpoint accepts search param but service.list_students does not filter by it"。Claude 拿到 reason 继续修。

这是为什么"长跑场景越靠近 8 小时，越值得用 agent 类型 hook"。

## 参考

- 文章原文：dev.to/shipwithaiio/how-to-build-a-self-verification-loop-in-claude-code-3-layers-20-minutes-m1p
- Anthropic 13.7 pp 数据：anthropic.com/engineering/effective-harnesses-for-long-running-agents
